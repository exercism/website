require "test_helper"

# Each event that can change whether a thread is listed, or how many posts
# everyone sees in it, updates the thread.
class Forum::Thread::VisibilityEventsTest < ActiveSupport::TestCase
  setup do
    create :user, :system
    @moderator = create :user, roles: [:moderator]
  end

  test "a new thread is listed once Jev passes its opening post" do
    author = create :user
    thread = Forum::Thread::Create.(author, Forum::Category.find(:off_topic), "A new thread", "Hello")
    assert_equal "unchecked_presume_unsafe", thread.first_post.moderation_status
    refute thread.reload.visible

    Moderation::UpdateContentStatus.(thread.first_post, :checked)
    assert thread.reload.visible
  end

  test "flagging an opening post takes the thread out of lists, and approving it brings it back" do
    thread = create :forum_thread
    opening = create :forum_post, thread:, user: thread.user

    Moderation::UpdateContentStatus.(opening, :flagged)
    refute thread.reload.visible

    Moderation::UpdateContentStatus.(opening, :approved, actor: @moderator)
    assert thread.reload.visible
  end

  test "a reply from someone else lists a held thread once others see it, and deleting it unlists the thread" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user, moderation_status: :flagged
    refute thread.reload.visible

    reply = Forum::Post::Create.(thread, create(:user), "A reply")
    refute thread.reload.visible
    Moderation::UpdateContentStatus.(reply, :checked)
    assert thread.reload.visible

    Forum::Post::Delete.(reply.reload)
    refute thread.reload.visible
  end

  test "rejecting an opening post that others replied to clears it and keeps the thread listed" do
    thread = create :forum_thread
    opening = create :forum_post, thread:, user: thread.user
    create(:forum_post, thread:)
    Moderation::UpdateContentStatus.(opening, :flagged)
    assert thread.reload.visible

    Moderation::UpdateContentStatus.(opening.reload, :rejected, actor: @moderator)
    assert opening.reload.deleted?
    assert thread.reload.visible
  end

  test "a replier going into purgatory unlists the held threads they kept listed, and leaving brings them back" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user, moderation_status: :unchecked_presume_unsafe
    replier = create :user
    create :forum_post, thread:, user: replier
    assert thread.reload.visible

    Moderation::UpdateUserStatus.(replier, :purgatory, User.system_user)
    refute thread.reload.visible

    Moderation::UpdateUserStatus.(replier, :none, @moderator)
    assert thread.reload.visible
  end

  test "an author's threads are unlisted while they are in purgatory, and listed again when they leave it" do
    author = create :user
    before = create :forum_thread, user: author, created_at: 1.day.ago
    create :forum_post, thread: before, user: author
    Moderation::UpdateUserStatus.(author, :purgatory, User.system_user)
    after = create :forum_thread, user: author
    create :forum_post, thread: after, user: author
    refute before.reload.visible
    refute after.reload.visible

    Moderation::UpdateUserStatus.(author.reload, :approved, @moderator)
    assert before.reload.visible
    assert after.reload.visible
  end

  test "disabling an author unlists their threads and drops their replies from counts, and enabling them brings both back" do
    author = create :user
    thread = create :forum_thread, user: author
    create :forum_post, thread:, user: author
    other = create :forum_thread
    create :forum_post, thread: other, user: other.user
    create :forum_post, thread: other, user: author
    assert_equal 2, other.reload.posts_count

    perform_enqueued_jobs do
      Moderation::UpdateUserStatus.(author, :disabled, @moderator)
    end
    refute thread.reload.visible
    assert_equal 1, other.reload.posts_count

    perform_enqueued_jobs do
      Moderation::UpdateUserStatus.(author.reload, :none, @moderator)
    end
    assert thread.reload.visible
    assert_equal 2, other.reload.posts_count
  end

  test "resetting an account recounts the threads it replied to" do
    ghost = create :user, :ghost
    thread = create :forum_thread, user: ghost
    create :forum_post, thread:, user: ghost, moderation_status: :unchecked_presume_unsafe
    replier = create :user
    create :forum_post, thread:, user: replier
    assert thread.reload.visible

    Forum::ResetUser.(replier)
    refute thread.reload.visible
  end

  test "moving the only reply from someone else out of a held thread unlists it, and lists the new thread" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user, moderation_status: :flagged
    reply = create(:forum_post, thread:)
    assert thread.reload.visible

    destination = Forum::Thread.new(title: "Moved replies", category: Forum::Category.find(:off_topic))
    moved_to = Forum::Thread::MovePosts.([reply.id], thread, destination)
    refute thread.reload.visible
    assert moved_to.reload.visible
  end

  test "posts_count counts a reply once Jev clears it" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    reply = Forum::Post::Create.(thread, create(:user), "A reply")
    assert_equal "unchecked_presume_unsafe", reply.moderation_status
    assert_equal 1, thread.reload.posts_count

    Moderation::UpdateContentStatus.(reply, :checked)
    assert_equal 2, thread.reload.posts_count
  end

  test "a thread's page uses posts_count for what everyone sees, and counts for anyone who sees more" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    replier = create :user
    create :forum_post, thread:, user: replier, moderation_status: :unchecked_presume_unsafe
    thread.reload
    assert_equal 1, thread.posts_count

    assert_equal 1, Forum::Post::RetrieveForThread.(thread).total_count
    assert_equal 1, Forum::Post::RetrieveForThread.(thread, user: create(:user)).total_count
    assert_equal 2, Forum::Post::RetrieveForThread.(thread, user: replier).total_count
    assert_equal 2, Forum::Post::RetrieveForThread.(thread, user: @moderator).total_count

    thread.update_column(:posts_count, 7)
    assert_equal 7, Forum::Post::RetrieveForThread.(thread.reload).total_count
  end
end

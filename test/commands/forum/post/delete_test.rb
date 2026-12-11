require "test_helper"

class Forum::Post::DeleteTest < ActiveSupport::TestCase
  test "removes a reply with its edit history, likes and notifications, and takes it off the thread's counts" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:)
    Forum::Post::Update.(reply, reply.user, "Edited")
    Forum::Post::Like.(reply, create(:user))
    notification = create :notification
    notification.update_columns(moderated_content_type: "Forum::Post", moderated_content_id: reply.id)

    Forum::Post::Delete.(reply.reload, actor: reply.user)

    refute Forum::Post.exists?(reply.id)
    refute Forum::PostRevision.exists?(post_id: reply.id)
    refute Forum::Like.exists?(post_id: reply.id)
    refute User::Notification.exists?(notification.id)
    thread.reload
    assert_equal 1, thread.posts_count
    assert_equal 0, thread.likes_count
    assert Forum::Thread.exists?(thread.id)
  end

  test "keeps the posts that replied to it, without the link" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:)
    answer = create(:forum_post, thread:, reply_to_post: reply)

    Forum::Post::Delete.(reply)

    assert_nil answer.reload.reply_to_post
  end

  test "leaves the images it showed for the nightly cleanup" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:)
    image = create :uploaded_image
    UploadedImage::Reference.create!(uploaded_image: image, referencer: reply)
    image.update_column(:unreferenced_at, 1.week.ago)

    Forum::Post::Delete.(reply)

    refute UploadedImage::Reference.exists?(referencer: reply)
    assert_in_delta Time.current, image.reload.unreferenced_at, 5
  end

  test "keeps its review items with what it said, and closes the open ones" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:, content_markdown: "Something rude")
    moderator = create :user, roles: [:moderator]
    Moderation::CreateReviewItem.(reply, reply.user, Moderation::Report.new(reporter: create(:user), reason: "Rude"), record: reply)
    item = ModerationItem.sole

    Forum::Post::Delete.(reply, actor: moderator)

    item.reload
    assert item.state_resolved?
    assert_equal "deleted", item.resolution
    assert_equal moderator, item.resolved_by
    assert_equal "Something rude", item.content_snapshot
  end

  test "moves the thread's last post back to the latest one left" do
    first_user = create :user
    thread = create :forum_thread
    first = create :forum_post, thread:, user: first_user, created_at: 2.hours.ago
    last = create :forum_post, thread:, created_at: 1.hour.ago
    thread.update!(last_posted_at: last.created_at, last_post_user: last.user)

    Forum::Post::Delete.(last)
    perform_enqueued_jobs

    thread.reload
    assert_equal first_user, thread.last_post_user
    assert_in_delta first.created_at, thread.last_posted_at, 1
  end

  test "unmarks the resolution" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:)
    thread.update!(resolution_post: reply, resolution_marked_by: thread.user)

    Forum::Post::Delete.(reply)

    thread.reload
    refute thread.resolved?
    assert_nil thread.resolution_marked_by
  end

  test "deleting the opening post of a thread with no replies deletes the thread" do
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user)

    Forum::Post::Delete.(first, actor: thread.user)

    refute Forum::Thread.exists?(thread.id)
    refute Forum::Post.exists?(first.id)
  end

  test "an author deleting their opening post after a reply keeps the thread and clears the post" do
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user, content_markdown: "My question")
    Forum::Post::Update.(first, thread.user, "My better question")
    Forum::Post::Like.(first.reload, create(:user))
    create(:forum_post, thread:)

    Forum::Post::Delete.(first.reload, actor: thread.user)

    first.reload
    assert first.deleted?
    assert_equal "", first.content_markdown
    assert_equal "", first.content_html
    assert_equal 0, first.likes_count
    assert_equal 0, first.revisions_count
    refute Forum::PostRevision.exists?(post_id: first.id)
    refute Forum::Like.exists?(post_id: first.id)
    thread.reload
    # The cleared opening post still counts, so the thread shows one reply.
    assert_equal 2, thread.posts_count
    assert_equal 0, thread.likes_count
  end

  test "an author deleting their opening post when every reply is their own deletes the thread" do
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user)
    create(:forum_post, thread:, user: thread.user)

    Forum::Post::Delete.(first, actor: thread.user)

    refute Forum::Thread.exists?(thread.id)
  end

  test "an author clearing their flagged opening post leaves nothing to check" do
    create :user, :system
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user, moderation_status: :flagged)
    create(:forum_post, thread:)

    Forum::Post::Delete.(first, actor: thread.user)

    assert first.reload.moderation_skipped?
    assert Forum::Thread.listed_for(create(:user)).exists?(thread.id)
  end

  test "a moderator deleting someone's opening post after someone else replied keeps the thread and clears the post" do
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user)
    reply = create(:forum_post, thread:)

    assert_equal :opening_post_cleared, Forum::Post::Delete.(first, actor: create(:user, roles: [:moderator]))

    assert first.reload.deleted?
    assert Forum::Post.exists?(reply.id)
  end

  test "a moderator deleting someone's opening post when every reply is the author's deletes the thread and its replies" do
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user)
    reply = create(:forum_post, thread:, user: thread.user)

    assert_equal :thread_deleted, Forum::Post::Delete.(first, actor: create(:user, roles: [:moderator]))

    refute Forum::Thread.exists?(thread.id)
    refute Forum::Post.exists?(reply.id)
  end

  test "deleting a post doesn't mean the thread is scored for reputation again, even if it was the answer" do
    thread = create :forum_thread, reputation_awarded: true
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:)
    thread.update!(resolution_post: reply)

    Forum::Post::Delete.(reply)

    assert thread.reload.reputation_awarded?
  end

  test "says what it did" do
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user)
    reply = create(:forum_post, thread:)
    create(:forum_post, thread:)

    assert_equal :reply_removed, Forum::Post::Delete.(reply, actor: reply.user)
    assert_equal :opening_post_cleared, Forum::Post::Delete.(first, actor: thread.user)
    assert_equal :thread_deleted, Forum::Post::Delete.(create(:forum_post, thread: create(:forum_thread)).reload)
  end

  test "deletes the thread once the last reply from someone else goes after its opening post was deleted" do
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user)
    create(:forum_post, thread:, user: thread.user)
    reply = create(:forum_post, thread:)
    other = create(:forum_post, thread:)
    Forum::Post::Delete.(first, actor: thread.user)

    assert_equal :reply_removed, Forum::Post::Delete.(reply.reload, actor: reply.user)
    assert Forum::Thread.exists?(thread.id)

    assert_equal :thread_deleted, Forum::Post::Delete.(other.reload, actor: other.user)
    refute Forum::Thread.exists?(thread.id)
  end

  test "decides whether the thread goes from the replies there are under the lock" do
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user)
    loaded = Forum::Post.find(first.id)
    assert loaded.deletes_thread?
    # A reply that lands after the author loaded the post, and before the delete.
    reply = create(:forum_post, thread:)

    assert_equal :opening_post_cleared, Forum::Post::Delete.(loaded, actor: thread.user)
    assert Forum::Post.exists?(reply.id)
  end

  test "refuses a post that was deleted after it was loaded" do
    thread = create :forum_thread
    create(:forum_post, thread:, user: thread.user)
    reply = create(:forum_post, thread:)
    Forum::Post.where(id: reply.id).delete_all

    assert_raises(ActiveRecord::RecordNotFound) { Forum::Post::Delete.(reply, actor: reply.user) }
  end

  test "an author's delete deletes the thread when the only replies from others are ones they can't see" do
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user)
    waiting = create(:forum_post, thread:, moderation_status: :unchecked_presume_unsafe)

    assert_equal :thread_deleted, Forum::Post::Delete.(first, actor: thread.user)
    refute Forum::Post.exists?(waiting.id)
  end

  test "rejecting an opening post after someone else replied keeps the thread and clears the post" do
    create :user, :system
    moderator = create :user, roles: [:moderator]
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user, moderation_status: :flagged)
    reply = create(:forum_post, thread:)

    Moderation::UpdateContentStatus.(first, :rejected, actor: moderator)

    assert first.reload.deleted?
    assert Forum::Post.exists?(reply.id)
    assert ModerationAction.exists?(subject: first, action: "content_rejected")
  end

  test "rejecting an opening post that deletes the thread closes the other posts' review items with the moderator" do
    create :user, :system
    moderator = create :user, roles: [:moderator]
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user, moderation_status: :flagged)
    reply = create(:forum_post, thread:, user: thread.user)
    Moderation::CreateReviewItem.(reply, reply.user, Moderation::Report.new(reporter: create(:user), reason: "Rude"),
      record: reply)

    Moderation::UpdateContentStatus.(first, :rejected, actor: moderator)

    refute Forum::Thread.exists?(thread.id)
    assert_equal moderator, ModerationItem.find_by(subject: reply).resolved_by
  end
end

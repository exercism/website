require "test_helper"

class Forum::Thread::UpdateCountsTest < ActiveSupport::TestCase
  test "leaves out a disabled author's posts, and brings them back when they are enabled" do
    thread = create :forum_thread
    first = create :forum_post, thread:, user: thread.user, likes_count: 1
    author = create :user
    reply = create :forum_post, thread:, user: author, likes_count: 2
    thread.update_columns(likes_count: 3, last_post_user_id: author.id, last_posted_at: reply.created_at)

    author.update_column(:moderation_status, User.moderation_statuses[:disabled])
    Forum::Thread::UpdateCounts.(thread)
    perform_enqueued_jobs

    thread.reload
    assert_equal [1, 1, 1, first.user],
      [thread.posts_count, thread.last_visible_post_number, thread.likes_count, thread.last_post_user]

    author.update_column(:moderation_status, User.moderation_statuses[:none])
    Forum::Thread::UpdateCounts.(thread)
    perform_enqueued_jobs

    thread.reload
    assert_equal [2, 2, 3, author], [thread.posts_count, thread.last_visible_post_number, thread.likes_count, thread.last_post_user]
  end

  test "the last visible post number skips a reply waiting for Jev, and moves to it once Jev clears it" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    create(:forum_post, thread:)
    waiting = create :forum_post, thread:, moderation_status: :unchecked_presume_unsafe

    Forum::Thread::UpdateCounts.(thread)
    assert_equal [2, 2], [thread.reload.posts_count, thread.last_visible_post_number]

    waiting.update_column(:moderation_status, Forum::Post.moderation_statuses[:skipped])
    Forum::Thread::UpdateCounts.(thread)
    assert_equal [3, 3], [thread.reload.posts_count, thread.last_visible_post_number]
  end

  test "works out the last post straight away when the last reply is deleted" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    reply = create(:forum_post, thread:)
    last = create(:forum_post, thread:)
    thread.update_columns(last_post_user_id: last.user_id, last_posted_at: last.created_at)

    last.destroy!
    Forum::Thread::UpdateCounts.(thread)

    thread.reload
    assert_equal reply.user, thread.last_post_user
    assert_equal reply.created_at, thread.last_posted_at
  end
end

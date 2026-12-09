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
    assert_equal [1, 1, first.user], [thread.posts_count, thread.likes_count, thread.last_post_user]

    author.update_column(:moderation_status, User.moderation_statuses[:none])
    Forum::Thread::UpdateCounts.(thread)
    perform_enqueued_jobs

    thread.reload
    assert_equal [2, 3, author], [thread.posts_count, thread.likes_count, thread.last_post_user]
  end
end

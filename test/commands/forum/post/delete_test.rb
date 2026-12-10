require "test_helper"

class Forum::Post::DeleteTest < ActiveSupport::TestCase
  test "hides the post and takes it off the thread's counts" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:)
    Forum::Post::Like.(reply, create(:user))

    Forum::Post::Delete.(reply.reload)

    assert reply.reload.deleted?
    assert_equal 2, reply.number
    thread.reload
    assert_equal 1, thread.posts_count
    assert_equal 0, thread.likes_count
    refute thread.deleted?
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
    thread.update!(resolution_post: reply)

    Forum::Post::Delete.(reply)

    refute thread.reload.resolved?
  end

  test "deleting the opening post deletes the thread" do
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user)

    Forum::Post::Delete.(first)

    assert thread.reload.deleted?
    refute first.reload.deleted?
  end

  test "deleting twice changes nothing" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:)

    2.times { Forum::Post::Delete.(reply) }

    assert_equal 1, thread.reload.posts_count
  end

  test "deleting a post doesn't mean the thread is scored for reputation again, even if it was the answer" do
    thread = create :forum_thread, reputation_awarded: true
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:)
    thread.update!(resolution_post: reply)

    Forum::Post::Delete.(reply)

    assert thread.reload.reputation_awarded?
  end
end

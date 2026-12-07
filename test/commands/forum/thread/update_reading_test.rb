require "test_helper"

class Forum::Thread::UpdateReadingTest < ActiveSupport::TestCase
  test "creates a reading and counts a view" do
    thread = thread_with_posts(5)
    user = create :user

    reading = Forum::Thread::UpdateReading.(thread, user, 3)

    assert_equal 3, reading.last_read_post_number
    assert_equal 1, thread.reload.views_count
  end

  test "only moves forwards, and counts one view per user" do
    thread = thread_with_posts(5)
    user = create :user
    Forum::Thread::UpdateReading.(thread, user, 4)

    assert_equal 4, Forum::Thread::UpdateReading.(thread, user, 2).last_read_post_number
    assert_equal 5, Forum::Thread::UpdateReading.(thread, user, 5).last_read_post_number
    assert_equal 1, thread.reload.views_count
  end

  test "clamps to the thread's posts" do
    thread = thread_with_posts(2)

    assert_equal 2, Forum::Thread::UpdateReading.(thread, create(:user), 99).last_read_post_number
  end

  test "clamps to the last post number, with gaps" do
    thread = thread_with_posts(2)
    create(:forum_post, thread:, number: 5)

    assert_equal 5, Forum::Thread::UpdateReading.(thread, create(:user), 99).last_read_post_number
  end

  test "reading a thread marks its forum notifications read" do
    user = create :user
    post = create :forum_post, number: 2
    notification = create :forum_post_notification, user:, params: { post: }, status: :unread
    other = create :forum_post_notification, user:, status: :unread

    Forum::Thread::UpdateReading.(post.thread, user, 1)

    assert notification.reload.read?
    assert other.reload.unread?
  end

  private
  def thread_with_posts(count)
    create(:forum_thread).tap { |thread| count.times { create :forum_post, thread: } }
  end
end

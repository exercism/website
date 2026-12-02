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

  test "clamps to the last post number, counting deleted posts" do
    thread = thread_with_posts(3)
    thread.posts.last.update!(deleted_at: Time.current)

    assert_equal 3, Forum::Thread::UpdateReading.(thread, create(:user), 99).last_read_post_number
  end

  private
  def thread_with_posts(count)
    create(:forum_thread).tap { |thread| count.times { create :forum_post, thread: } }
  end
end

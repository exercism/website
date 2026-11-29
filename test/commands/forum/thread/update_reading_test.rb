require "test_helper"

class Forum::Thread::UpdateReadingTest < ActiveSupport::TestCase
  test "creates a reading and counts a view" do
    thread = create :forum_thread, posts_count: 5
    user = create :user

    reading = Forum::Thread::UpdateReading.(thread, user, 3)

    assert_equal 3, reading.last_read_post_number
    assert_equal 1, thread.reload.views_count
  end

  test "only moves forwards, and counts one view per user" do
    thread = create :forum_thread, posts_count: 5
    user = create :user
    Forum::Thread::UpdateReading.(thread, user, 4)

    assert_equal 4, Forum::Thread::UpdateReading.(thread, user, 2).last_read_post_number
    assert_equal 5, Forum::Thread::UpdateReading.(thread, user, 5).last_read_post_number
    assert_equal 1, thread.reload.views_count
  end

  test "clamps to the thread's posts" do
    thread = create :forum_thread, posts_count: 2

    assert_equal 2, Forum::Thread::UpdateReading.(thread, create(:user), 99).last_read_post_number
  end
end

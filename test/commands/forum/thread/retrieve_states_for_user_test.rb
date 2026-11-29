require "test_helper"

class Forum::Thread::RetrieveStatesForUserTest < ActiveSupport::TestCase
  test "returns each thread's state" do
    user = create :user
    read = create :forum_thread, posts_count: 4
    fresh = create :forum_thread, posts_count: 2
    staff = create :forum_thread, category: create(:forum_category, :staff_only)
    create :forum_thread_reading, user:, thread: read, last_read_post_number: 1

    states = Forum::Thread::RetrieveStatesForUser.(user, [read.id, fresh.id, staff.id])

    assert_equal({
      read.id => { last_read_post_number: 1, unread_count: 3, is_new: false },
      fresh.id => { last_read_post_number: nil, unread_count: 0, is_new: true }
    }, states)
  end
end

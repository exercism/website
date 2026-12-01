require "test_helper"

class Forum::AssembleThreadListTest < ActiveSupport::TestCase
  test "has a page of threads and the user's state in each" do
    user = create :user
    thread = create :forum_thread, posts_count: 3
    create :forum_thread_reading, user:, thread:, last_read_post_number: 1

    actual = Forum::AssembleThreadList.(Forum::Thread.page(1), user)

    assert_equal [Forum::SerializeThreadSummary.(thread)], actual[:threads][:results]
    assert_equal({ thread.id => { last_read_post_number: 1, unread_count: 2, is_new: false } }, actual[:thread_states])
  end

  test "has no states for a signed-out visitor" do
    create :forum_thread

    assert_equal({}, Forum::AssembleThreadList.(Forum::Thread.page(1), nil)[:thread_states])
  end
end

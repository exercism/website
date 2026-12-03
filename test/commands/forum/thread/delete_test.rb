require "test_helper"

class Forum::Thread::DeleteTest < ActiveSupport::TestCase
  test "hides the thread and takes it off its category's count" do
    thread = create :forum_thread
    category = thread.category

    Forum::Thread::Delete.(thread)

    assert thread.reload.deleted?
    assert_equal 0, category.reload.threads_count
  end

  test "deleting twice changes nothing" do
    thread = create :forum_thread
    create :forum_thread, category: thread.category

    2.times { Forum::Thread::Delete.(thread) }

    assert_equal 1, thread.category.reload.threads_count
  end
end

require "test_helper"

class Forum::Thread::RecordAnonymousViewTest < ActiveSupport::TestCase
  test "counts each address once for each thread" do
    thread = create :forum_thread
    other = create :forum_thread

    2.times { Forum::Thread::RecordAnonymousView.(thread, "203.0.113.1") }
    Forum::Thread::RecordAnonymousView.(thread, "203.0.113.2")
    Forum::Thread::RecordAnonymousView.(other, "203.0.113.1")

    assert_equal 2, thread.reload.views_count
    assert_equal 1, other.reload.views_count
    assert_equal 3, Forum::ThreadAnonymousView.count
  end

  test "keeps no address" do
    thread = create :forum_thread

    Forum::Thread::RecordAnonymousView.(thread, "203.0.113.1")

    refute_includes Forum::ThreadAnonymousView.sole.attributes.values.map(&:to_s).join(" "), "203.0.113.1"
  end
end

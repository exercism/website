require "test_helper"

class Forum::Thread::WatchTest < ActiveSupport::TestCase
  test "starts a watch" do
    user = create :user
    thread = create :forum_thread

    Forum::Thread::Watch.(thread, user)

    assert Forum::ThreadWatch.find_by!(user:, thread:).watching?
  end

  test "turns a muted thread back into a watched one" do
    watch = create :forum_thread_watch, watching: false

    Forum::Thread::Watch.(watch.thread, watch.user)

    assert watch.reload.watching?
    assert_equal 1, Forum::ThreadWatch.count
  end
end

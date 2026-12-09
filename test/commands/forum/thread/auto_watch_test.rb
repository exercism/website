require "test_helper"

class Forum::Thread::AutoWatchTest < ActiveSupport::TestCase
  test "starts a watch for a user who has none" do
    user = create :user
    thread = create :forum_thread

    Forum::Thread::AutoWatch.(thread, user)

    assert Forum::ThreadWatch.find_by!(user:, thread:).watching?
  end

  test "leaves a muted thread muted" do
    watch = create :forum_thread_watch, watching: false

    Forum::Thread::AutoWatch.(watch.thread, watch.user)

    refute watch.reload.watching?
  end

  test "keeps a watched thread watched" do
    watch = create :forum_thread_watch, watching: true

    Forum::Thread::AutoWatch.(watch.thread, watch.user)

    assert watch.reload.watching?
    assert_equal 1, Forum::ThreadWatch.count
  end
end

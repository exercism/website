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

  test "replying watches the thread, unless it is muted" do
    thread = create :forum_thread
    replier = create :user
    muter = create :user
    create :forum_thread_watch, thread:, user: muter, watching: false

    Forum::Post::Create.(thread, replier, "Hello")
    Forum::Post::Create.(thread, muter, "Hello again")

    assert Forum::ThreadWatch.find_by!(user: replier, thread:).watching?
    refute Forum::ThreadWatch.find_by!(user: muter, thread:).watching?
  end
end

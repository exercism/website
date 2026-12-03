require "test_helper"

class Forum::Thread::UnwatchTest < ActiveSupport::TestCase
  test "mutes a watched thread" do
    watch = create :forum_thread_watch

    Forum::Thread::Unwatch.(watch.thread, watch.user)

    refute watch.reload.watching?
  end

  test "keeps a row with watching false for a thread the user never watched" do
    user = create :user
    thread = create :forum_thread

    Forum::Thread::Unwatch.(thread, user)

    refute Forum::ThreadWatch.find_by!(user:, thread:).watching?
  end
end

require "test_helper"

class Forum::ThreadWatchTest < ActiveSupport::TestCase
  test "keeps the thread's watchers count right as watches are made, muted and removed" do
    thread = create :forum_thread
    assert_equal 0, thread.reload.watchers_count

    watch = create :forum_thread_watch, thread:, watching: true
    create :forum_thread_watch, thread:, watching: false
    assert_equal 1, thread.reload.watchers_count

    watch.update!(watching: false)
    assert_equal 0, thread.reload.watchers_count

    watch.update!(watching: true)
    assert_equal 1, thread.reload.watchers_count

    watch.destroy!
    assert_equal 0, thread.reload.watchers_count
  end
end

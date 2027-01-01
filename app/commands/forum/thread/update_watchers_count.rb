# Call this after any write that skips Forum::ThreadWatch's callbacks, such as a bulk delete.
class Forum::Thread::UpdateWatchersCount
  include Mandate

  initialize_with :thread_ids

  def call
    Forum::Thread.where(id: thread_ids).update_all(<<~SQL)
      watchers_count = (
        SELECT COUNT(*) FROM forum_thread_watches
        WHERE forum_thread_watches.thread_id = forum_threads.id AND forum_thread_watches.watching
      )
    SQL
  end
end

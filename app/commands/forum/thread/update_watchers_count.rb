# Works out again how many people are watching each of the threads, leaving out
# those who muted them. Every change to a thread's watches calls this, so that
# the thread page can show the count without counting the watches. Writes that
# skip Forum::ThreadWatch's callbacks (delete_all, raw SQL) call it themselves.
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

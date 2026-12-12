# Tells everyone who has the thread open that something on it changed, so that
# their page asks for it again (see Inertia::Forum::Thread). The commands that
# change what the page shows call this, as most of them skip callbacks.
# The message goes out once the change is committed, so a page never loads the
# thread from before it.
class Forum::Thread::NotifyReaders
  include Mandate

  initialize_with :thread

  def call
    ActiveRecord.after_all_transactions_commit { InertiaRails.broadcast(thread) }
  end
end

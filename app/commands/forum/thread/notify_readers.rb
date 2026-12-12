# Tells everyone who has the thread open, or a list it can be in, that something
# changed, so that their page asks for it again (see Inertia::Forum::Thread and
# Inertia::Forum::Threads). The commands that change what those pages show call
# this, as most of them skip callbacks.
# The message goes out once the change is committed, so a page never loads the
# thread from before it.
#
# A change that the lists don't show, such as a like, passes lists: false. If the
# thread changed category, moved_from is the one it left, as its lists change too.
class Forum::Thread::NotifyReaders
  include Mandate

  initialize_with :thread, lists: true, moved_from: nil

  def call
    streams = [thread, *list_streams]
    ActiveRecord.after_all_transactions_commit { InertiaRails.broadcast(streams:) }
  end

  private
  def list_streams
    return [] unless lists

    [thread.category, moved_from].compact.uniq.map(&:live_stream)
  end
end

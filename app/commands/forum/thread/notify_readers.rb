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

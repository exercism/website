# Deletes a thread by hiding it from everyone but moderators. Its posts stay as
# they are, so moderators can still read it.
class Forum::Thread::Delete
  include Mandate

  initialize_with :thread

  def call
    thread.with_lock do
      thread.update!(deleted_at: Time.current) unless thread.deleted?
    end
  end
end

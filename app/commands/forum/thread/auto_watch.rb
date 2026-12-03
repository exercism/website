# Starts the user watching a thread they have just written in. A user who has
# already watched or muted the thread keeps that choice.
class Forum::Thread::AutoWatch
  include Mandate

  initialize_with :thread, :user

  def call
    Forum::ThreadWatch.create_or_find_by!(user:, thread:) { |w| w.watching = true }
  end
end

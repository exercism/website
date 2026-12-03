# Starts the user watching the thread, or watching it again after they muted it.
class Forum::Thread::Watch
  include Mandate

  initialize_with :thread, :user

  def call
    watch = Forum::ThreadWatch.create_or_find_by!(user:, thread:) { |w| w.watching = true }
    watch.update!(watching: true) unless watch.watching?
    watch
  end
end

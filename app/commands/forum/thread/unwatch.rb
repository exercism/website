# Mutes the thread for the user. The row stays with watching false, so writing
# in the thread later doesn't start a watch again.
class Forum::Thread::Unwatch
  include Mandate

  initialize_with :thread, :user

  def call
    watch = Forum::ThreadWatch.create_or_find_by!(user:, thread:) { |w| w.watching = false }
    watch.update!(watching: false) if watch.watching?
    watch
  end
end

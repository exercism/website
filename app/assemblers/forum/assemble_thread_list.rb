# A page of threads, with the user's unread and new markers for each of them.
class Forum::AssembleThreadList
  include Mandate

  initialize_with :threads, :user

  def call
    {
      threads: SerializePaginatedCollection.(threads, serializer: Forum::SerializeThreads),
      thread_states:
    }
  end

  private
  def thread_states
    return {} if user.nil?

    Forum::Thread::RetrieveStatesForUser.(user, threads.map(&:id))
  end
end

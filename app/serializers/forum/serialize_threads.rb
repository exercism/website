class Forum::SerializeThreads
  include Mandate

  initialize_with :threads

  def call
    authors = Forum::Thread::RetrieveParticipants.(threads).transform_values { |user| Forum::SerializeAuthor.(user) }
    threads.map { |thread| Forum::SerializeThreadSummary.(thread, authors:) }
  end
end

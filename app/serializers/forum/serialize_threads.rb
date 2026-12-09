class Forum::SerializeThreads
  include Mandate

  initialize_with :threads

  def call
    users = Forum::Thread.participants_by_id(threads)
    threads.map { |thread| Forum::SerializeThreadSummary.(thread, users:) }
  end
end

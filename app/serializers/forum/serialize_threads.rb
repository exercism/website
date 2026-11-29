class Forum::SerializeThreads
  include Mandate

  initialize_with :threads

  def call = threads.map { |thread| Forum::SerializeThreadSummary.(thread) }
end

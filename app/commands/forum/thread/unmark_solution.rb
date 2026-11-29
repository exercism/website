class Forum::Thread::UnmarkSolution
  include Mandate

  initialize_with :thread

  def call = thread.update!(solution_post: nil)
end

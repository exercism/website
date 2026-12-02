class Forum::Thread::MarkSolution
  include Mandate

  initialize_with :thread, :post

  def call
    raise Forum::ThreadDeletedError if thread.deleted?
    raise Forum::PostNotInThreadError unless post.thread_id == thread.id
    raise Forum::PostNotInThreadError if post.number == 1
    raise Forum::PostDeletedError if post.deleted?

    thread.update!(solution_post: post)
  end
end

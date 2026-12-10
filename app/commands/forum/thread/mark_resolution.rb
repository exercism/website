# Marks a reply as the thread's answer, and records who marked it: the thread's
# author or a moderator.
class Forum::Thread::MarkResolution
  include Mandate

  initialize_with :thread, :post, :marked_by

  def call
    raise Forum::ThreadDeletedError if thread.deleted?
    raise Forum::PostNotInThreadError unless post.thread_id == thread.id
    raise Forum::PostNotInThreadError if post.number == 1
    raise Forum::PostDeletedError if post.deleted?

    thread.update!(resolution_post: post, resolution_marked_by: marked_by, reputation_awarded: false)
  end
end

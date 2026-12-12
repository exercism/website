# Marks a reply as the thread's answer, and records who marked it: the thread's
# author or a moderator.
class Forum::Thread::MarkResolution
  include Mandate

  initialize_with :thread, :post, :marked_by

  def call
    raise Forum::PostNotInThreadError unless post.thread_id == thread.id
    raise Forum::PostNotInThreadError if post.number == 1

    # The lock waits for a delete of the post or thread that is under way, and
    # then the post is checked again.
    thread.with_lock do
      raise Forum::PostNotInThreadError unless Forum::Post.exists?(id: post.id, thread_id: thread.id)

      thread.update!(resolution_post: post, resolution_marked_by: marked_by, reputation_awarded: false)
    end
    Forum::Thread::NotifyReaders.(thread)
  end
end

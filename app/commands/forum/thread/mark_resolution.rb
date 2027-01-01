class Forum::Thread::MarkResolution
  include Mandate

  initialize_with :thread, :post, :marked_by

  def call
    raise Forum::PostNotInThreadError unless post.thread_id == thread.id
    raise Forum::PostNotInThreadError if post.number == 1

    # Lock the thread, so a delete under way finishes first, then check the post again.
    thread.with_lock do
      raise Forum::PostNotInThreadError unless Forum::Post.exists?(id: post.id, thread_id: thread.id)

      thread.update!(resolution_post: post, resolution_marked_by: marked_by, reputation_awarded: false)
    end
    Forum::Thread::NotifyReaders.(thread)
  end
end

class Forum::Post::Unlike
  include Mandate

  initialize_with :post, :user

  # The thread is locked first, as deletes do, so an unlike and a delete never wait on each other's locks.
  def call
    post.thread.with_lock do
      deleted = Forum::Like.where(post:, user:).delete_all
      decrement! if deleted.positive?
    end
    Forum::Thread::NotifyReaders.(post.thread, lists: false)
    post.reload
  end

  private
  def decrement!
    Forum::Post.where(id: post.id).where("likes_count > 0").update_all("likes_count = likes_count - 1")
    Forum::Thread.where(id: post.thread_id).where("likes_count > 0").update_all("likes_count = likes_count - 1")
  end
end

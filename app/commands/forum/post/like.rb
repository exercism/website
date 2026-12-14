class Forum::Post::Like
  include Mandate

  initialize_with :post, :user

  # The thread is locked first, as deleting a post or a thread does, so a like
  # and a delete never wait on each other's locks. A post deleted meanwhile
  # raises ActiveRecord::RecordNotFound.
  def call
    post.thread.with_lock do
      like = Forum::Like.create_or_find_by!(post: Forum::Post.find(post.id), user:)
      increment! if like.previously_new_record?
    end
    Forum::Thread::NotifyReaders.(post.thread, lists: false)
    post.reload
  end

  private
  def increment!
    Forum::Post.where(id: post.id).update_all("likes_count = likes_count + 1")
    Forum::Thread.where(id: post.thread_id).update_all("likes_count = likes_count + 1")
  end
end

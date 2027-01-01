class Forum::Post::Like
  include Mandate

  initialize_with :post, :user

  # Lock the thread before the post, as deletes do, so a like and a delete can't deadlock.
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

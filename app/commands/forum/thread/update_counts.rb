class Forum::Thread::UpdateCounts
  include Mandate

  queue_as :background

  initialize_with :thread

  def call
    thread.with_lock do
      thread.update_columns(**Forum::Thread::CountPostsEveryoneSees.(thread), likes_count: shown_posts.sum(:likes_count))
      Forum::Thread::UpdateLastPost.(thread)
    end
    thread.update_posters_later
    Forum::Thread::NotifyReaders.(thread)
  end

  private
  def shown_posts = Forum::Post.shown.where(thread_id: thread.id)
end

# Works out the thread's post and like counts and its last post and People again, from the
# posts that are shown (see Forum::Post.shown). Disabling a post's author, or
# enabling them again, calls this for each thread they posted in.
class Forum::Thread::UpdateCounts
  include Mandate

  queue_as :background

  initialize_with :thread

  def call
    thread.with_lock do
      thread.update_columns(posts_count: shown_posts.count, likes_count: shown_posts.sum(:likes_count))
    end
    Forum::Thread::UpdatePosters.(thread)
  end

  private
  def shown_posts = Forum::Post.shown.where(thread_id: thread.id)
end

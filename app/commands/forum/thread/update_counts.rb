# Works out the thread's post and like counts and its last post and People again, from the
# posts that are shown (see Forum::Post.shown). posts_count always counts the
# opening post, even once it is deleted or hidden, so the pages can take one off
# it to count the replies. Disabling a post's author, or enabling them again,
# calls this for each thread they posted in.
class Forum::Thread::UpdateCounts
  include Mandate

  queue_as :background

  initialize_with :thread

  def call
    thread.with_lock do
      thread.update_columns(posts_count: counted_posts.count, likes_count: shown_posts.sum(:likes_count))
    end
    thread.update_posters_later
  end

  private
  def shown_posts = Forum::Post.shown.where(thread_id: thread.id)
  def counted_posts = shown_posts.or(Forum::Post.where(thread_id: thread.id, number: 1))
end

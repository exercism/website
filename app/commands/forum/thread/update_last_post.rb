# Works out a thread's last post (last_posted_at and last_post_user) from the
# posts that are shown (see Forum::Post.shown). It is one query on the thread's
# own posts, so Forum::Thread::UpdateCounts calls it straight away when a post is
# deleted, moved or moderated. The lists' order and Activity column, and "Thread
# at a glance", then don't wait for a background job. Forum::Thread::UpdatePosters
# works out the slower People column later.
class Forum::Thread::UpdateLastPost
  include Mandate

  initialize_with :thread

  def call
    return if last_post.nil?

    thread.update_columns(last_posted_at: last_post.created_at, last_post_user_id: last_post.user_id)
  end

  private
  memoize
  def last_post = thread.posts.shown.reorder(number: :desc).select(:created_at, :user_id).first
end

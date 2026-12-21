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

# Sets the thread's last post to the latest one that is shown (see Forum::Post.shown).
# Deleting a post, a moderator deciding on one, and disabling its author call this.
class Forum::Thread::UpdateLastPost
  include Mandate

  initialize_with :thread

  def call
    last_post = thread.posts.shown.reorder(number: :desc).first
    return if last_post.nil?

    thread.update_columns(last_posted_at: last_post.created_at, last_post_user_id: last_post.user_id)
  end
end

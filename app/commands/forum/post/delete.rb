# Deletes a post by hiding it. The row stays, so its number stays taken and
# links to later posts keep working, and its author can still see it.
# Deleting a thread's opening post deletes the whole thread, as in Discourse.
class Forum::Post::Delete
  include Mandate

  initialize_with :post

  def call
    return Forum::Thread::Delete.(post.thread) if post.number == 1

    ActiveRecord::Base.transaction do
      thread.lock!
      post.lock!
      next if post.deleted?

      post.update!(deleted_at: Time.current)
      thread.update!(thread_changes)
    end
  end

  private
  def thread = post.thread

  def thread_changes
    {
      posts_count: [thread.posts_count - 1, 0].max,
      likes_count: [thread.likes_count - post.likes_count, 0].max,
      **solution_changes,
      **last_post_changes
    }
  end

  def solution_changes = thread.solution_post_id == post.id ? { solution_post_id: nil } : {}

  # The thread's last post is now the latest one that hasn't been deleted.
  def last_post_changes
    last_post = thread.posts.not_deleted.reorder(number: :desc).first
    return {} if last_post.nil?

    { last_posted_at: last_post.created_at, last_post_user_id: last_post.user_id }
  end
end

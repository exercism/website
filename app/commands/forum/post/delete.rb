# Deletes a reply, as on Discourse. The row stays, and everyone but moderators sees
# it as a placeholder in its place, so post numbers and links keep working.
# Deleting a thread's opening post deletes the whole thread.
class Forum::Post::Delete
  include Mandate

  initialize_with :post

  def call
    return Forum::Thread::Delete.(post.thread) if post.number == 1

    deleted = post.with_lock do
      next false if post.deleted?

      post.update!(deleted_at: Time.current)
      true
    end
    return unless deleted

    # The counts can't be set with update!, because counter caches are read-only.
    thread.with_lock { thread.update_columns(thread_changes) }
  end

  private
  def thread = post.thread

  def thread_changes
    {
      posts_count: [thread.posts_count - 1, 0].max,
      likes_count: [thread.likes_count - post.likes_count, 0].max,
      **resolution_changes,
      **last_post_changes
    }
  end

  def resolution_changes = thread.resolution_post_id == post.id ? { resolution_post_id: nil } : {}

  # The thread's last post is now the latest one that hasn't been deleted.
  def last_post_changes
    last_post = thread.posts.not_deleted.reorder(number: :desc).first
    return {} if last_post.nil?

    { last_posted_at: last_post.created_at, last_post_user_id: last_post.user_id }
  end
end

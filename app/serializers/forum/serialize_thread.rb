# A thread at the top of its own page.
class Forum::SerializeThread
  include Mandate

  initialize_with :thread

  def call
    Forum::SerializeThreadSummary.(thread).merge(
      resolution_post: resolution_post,
      watchers_count: thread.watchers_count,
      # Only moderators can see a deleted thread.
      is_deleted: thread.deleted?
    )
  end

  private
  # Enough of the answer for the box under the opening post, wherever the answer
  # is in the thread. While a moderator checks it, it has no author or excerpt.
  def resolution_post
    return nil unless thread.resolved?

    post = thread.resolution_post
    {
      id: post.id,
      number: post.number,
      author: post.pending_moderation? ? nil : Forum::SerializeAuthor.(post.user),
      excerpt: post.pending_moderation? ? "" : Forum::Post::Excerpt.(post),
      marked_by: Forum::SerializeAuthor.(thread.resolution_marked_by)
    }
  end
end

# A thread at the top of its own page.
class Forum::SerializeThread
  include Mandate

  initialize_with :thread

  def call
    Forum::SerializeThreadSummary.(thread).merge(
      resolution_post: resolution_post,
      watchers_count: thread.watchers_count
    )
  end

  private
  # Enough of the answer for the box under the opening post, wherever the answer
  # is in the thread. If others don't see the answer as normal (it is being
  # checked, or its author is disabled), it has no author or excerpt.
  def resolution_post
    return nil unless thread.resolved?

    post = thread.resolution_post
    shown = post.shown_to_others?
    {
      id: post.id,
      number: post.number,
      author: shown ? Forum::SerializeAuthor.(post.user) : nil,
      excerpt: shown ? Forum::Post::Excerpt.(post) : "",
      marked_by: Forum::SerializeAuthor.(thread.resolution_marked_by)
    }
  end
end

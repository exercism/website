# A thread at the top of its own page.
class Forum::SerializeThread
  include Mandate

  initialize_with :thread

  def call
    Forum::SerializeThreadSummary.(thread).merge(
      resolution_post: resolution_post,
      # Only moderators can see a deleted thread.
      is_deleted: thread.deleted?
    )
  end

  private
  def resolution_post
    return nil unless thread.resolved?

    { id: thread.resolution_post.id, number: thread.resolution_post.number }
  end
end

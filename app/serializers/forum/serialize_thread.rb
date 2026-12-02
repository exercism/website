# A thread at the top of its own page.
class Forum::SerializeThread
  include Mandate

  initialize_with :thread

  def call
    Forum::SerializeThreadSummary.(thread).merge(
      solution_post: solution_post,
      # Only the author can see a deleted thread.
      is_deleted: thread.deleted?
    )
  end

  private
  def solution_post
    return nil unless thread.solved?

    { id: thread.solution_post.id, number: thread.solution_post.number }
  end
end

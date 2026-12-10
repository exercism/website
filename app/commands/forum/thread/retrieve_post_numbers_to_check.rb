# The numbers of the thread's posts that a moderator has to decide on, across
# every page, in order. These are the posts that Forum::SerializePost gives a
# moderator as flagged, author_in_purgatory or reported, so the count beside
# the thread matches the amber bands on its posts.
class Forum::Thread::RetrievePostNumbersToCheck
  include Mandate

  initialize_with :thread

  def call
    flagged.or(by_author_in_purgatory).or(reported).pluck(:number)
  end

  private
  # A post waiting for Jev isn't a moderator's decision yet.
  def posts
    thread.posts.not_deleted.joins(:user).
      where.not(moderation_status: Forum::Post::AWAITING_CHECK_STATUSES)
  end

  def flagged = posts.where(moderation_status: :flagged)

  def by_author_in_purgatory = posts.where(users: { moderation_status: :purgatory })

  # While a post's author is disabled, the post shows as deleted, and its items
  # wait outside the queue.
  def reported
    posts.where.not(users: { moderation_status: :disabled }).
      where(id: ModerationItem.open_items.where(subject_type: Forum::Post.name).select(:subject_id))
  end
end

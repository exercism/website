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
  # A post waiting for Jev isn't a moderator's decision yet. While a post's
  # author is disabled, the post shows as deleted, and its items wait outside
  # the queue.
  def posts
    thread.posts.not_deleted.
      where.not(moderation_status: [*Forum::Post::AWAITING_CHECK_STATUSES, :author_disabled])
  end

  def flagged = posts.where(moderation_status: :flagged)

  # Joining users would make Postgres hash the whole users table, so this looks
  # up the few users in purgatory instead (index_users_on_moderation_status).
  def by_author_in_purgatory = posts.where(user_id: User.in_purgatory.select(:id))

  def reported
    posts.where(id: ModerationItem.open_items.where(subject_type: Forum::Post.name).select(:subject_id))
  end
end

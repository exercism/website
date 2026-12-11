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
  # Joining users would make Postgres hash the whole users table, so each
  # condition on the author looks up the few users with that status instead
  # (index_users_on_moderation_status).
  def posts
    thread.posts.not_deleted.
      where.not(moderation_status: Forum::Post::AWAITING_CHECK_STATUSES)
  end

  def flagged = posts.where(moderation_status: :flagged)

  def by_author_in_purgatory = posts.where(user_id: authors(:purgatory))

  # While a post's author is disabled, the post shows as deleted, and its items
  # wait outside the queue.
  def reported
    posts.where.not(user_id: authors(:disabled)).
      where(id: ModerationItem.open_items.where(subject_type: Forum::Post.name).select(:subject_id))
  end

  def authors(moderation_status) = User.where(moderation_status:).select(:id)
end

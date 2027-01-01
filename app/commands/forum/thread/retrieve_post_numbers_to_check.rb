class Forum::Thread::RetrievePostNumbersToCheck
  include Mandate

  initialize_with :thread

  # Keep this the same as the posts Forum::SerializePost marks for moderators, so the count matches the amber bands.
  def call
    flagged.or(by_author_in_purgatory).or(reported).pluck(:number)
  end

  private
  def posts
    thread.posts.not_deleted.
      where.not(moderation_status: [*Forum::Post::AWAITING_CHECK_STATUSES, :author_disabled])
  end

  def flagged = posts.where(moderation_status: :flagged)

  # Use a subquery, because joining users makes Postgres hash the whole users table.
  def by_author_in_purgatory = posts.where(user_id: User.in_purgatory.select(:id))

  def reported
    posts.where(id: ModerationItem.open_items.where(subject_type: Forum::Post.name).select(:subject_id))
  end
end

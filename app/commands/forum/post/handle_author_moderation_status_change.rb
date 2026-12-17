class Forum::Post::HandleAuthorModerationStatusChange
  include Mandate

  initialize_with :user, from: Mandate::NO_DEFAULT

  def call
    return unless purgatory_or_disabled?

    Forum::Thread::UpdateVisibilities.(Forum::Thread.started_or_replied_to_by(user))
    update_counts_later!
    update_posters_later!
    queue_discourser_badge!
  end

  private
  def update_counts_later!
    return unless disabled?

    threads.find_each { |thread| Forum::Thread::UpdateCounts.defer(thread) }
  end

  def update_posters_later!
    return if disabled?

    threads.find_each(&:update_posters_later)
  end

  def queue_discourser_badge!
    return if user.in_purgatory? || user.disabled?

    Forum::Post::QueueDiscourserBadge.(user)
  end

  def purgatory_or_disabled? = statuses.intersect?(%w[purgatory disabled])
  def disabled? = statuses.include?("disabled")
  def threads = Forum::Thread.where(id: Forum::Post.where(user_id: user.id).select(:thread_id))

  memoize
  def statuses = [from.to_s, user.moderation_status.to_s]
end

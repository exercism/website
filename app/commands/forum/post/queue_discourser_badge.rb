class Forum::Post::QueueDiscourserBadge
  include Mandate

  initialize_with :user, context: nil

  def call
    return if user.in_purgatory? || user.disabled?

    AwardBadgeJob.perform_later(user, :discourser, context:)
  end
end

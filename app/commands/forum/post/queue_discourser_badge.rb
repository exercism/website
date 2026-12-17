class Forum::Post::QueueDiscourserBadge
  include Mandate

  initialize_with :user, context: nil

  # After commit, so the job sees the post as others do.
  def call
    return if user.in_purgatory? || user.disabled?

    ActiveRecord.after_all_transactions_commit do
      AwardBadgeJob.perform_later(user, :discourser, context:)
    end
  end
end

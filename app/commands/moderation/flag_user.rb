# Moderation::Flag calls this to put an untrusted user in purgatory, so a moderator can decide on them.
# If a user is already in purgatory, a new report still reaches the moderator as another review item.
class Moderation::FlagUser
  include Mandate

  initialize_with :user, :cause, text: nil

  def call
    return unless user.can_enter_purgatory? || (user.in_purgatory? && cause.report?)

    ActiveRecord::Base.transaction do
      Moderation::CreateReviewItem.(user, user, cause, text:)
      User::SetModerationStatus.(user, :purgatory, User.system_user, reason: cause.reason) if user.moderation_none?
    end
  end
end

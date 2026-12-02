class User::FlagForModeration
  include Mandate

  initialize_with :user, reason: nil

  def call
    return unless user.moderation_none?

    User::SetModerationStatus.(user, :purgatory, User.find(User::SYSTEM_USER_ID), reason:)
  end
end

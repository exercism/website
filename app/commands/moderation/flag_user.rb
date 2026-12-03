# Moderation::Flag calls this to put an untrusted user in purgatory, so a moderator can decide on them.
# If a user is already in purgatory, a new report still reaches the moderator as another review item.
class Moderation::FlagUser
  include Mandate

  initialize_with :user, :cause, text: nil

  def call
    return unless user.can_enter_purgatory? || (user.in_purgatory? && cause.report?)

    ActiveRecord::Base.transaction do
      create_review_item!
      enter_purgatory!
    end
  end

  private
  def create_review_item! = Moderation::CreateReviewItem.(user, user, cause, text:)

  def enter_purgatory!
    return unless user.moderation_none?

    Moderation::UpdateUserStatus.(user, :purgatory, User.system_user, reason: cause.reason)
  end
end

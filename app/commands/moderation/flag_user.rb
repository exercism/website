# Moderation::Flag calls this to put an untrusted user in purgatory, so a moderator can decide on them.
# If a user is already in purgatory, a new report still reaches the moderator as another review item.
class Moderation::FlagUser
  include Mandate

  initialize_with :user, :cause, text: nil, record: nil, context: nil

  def call
    return unless user.can_enter_purgatory? || reported_in_purgatory?

    ActiveRecord::Base.transaction do
      create_review_item!
      enter_purgatory!
    end
  end

  private
  def enter_purgatory!
    return unless user.can_enter_purgatory?

    Moderation::UpdateUserStatus.(user, :purgatory, User.system_user, reason: cause.reason)
  end

  def create_review_item! = Moderation::CreateReviewItem.(user, user, cause, text:, record:, context:)
  def reported_in_purgatory? = user.in_purgatory? && cause.report?
end

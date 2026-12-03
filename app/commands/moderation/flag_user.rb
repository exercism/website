# Puts an untrusted user in purgatory and records why, so a moderator can decide.
class Moderation::FlagUser
  include Mandate

  initialize_with :user, source: :system, reason: nil, reporter: nil, flagged_question: nil, text: nil

  def call
    return unless user.can_enter_purgatory? || (user.in_purgatory? && report?)

    ActiveRecord::Base.transaction do
      item = Moderation::CreateReviewItem.(user, user, source, reason:, reporter:, flagged_question:, text:)
      User::SetModerationStatus.(user, :purgatory, User.system_user, reason:) if user.moderation_none?
      item
    end
  end

  private
  def report? = source.to_s == "report"
end

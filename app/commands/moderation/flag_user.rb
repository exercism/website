# Puts an untrusted user in purgatory and records why, so a moderator can decide.
class Moderation::FlagUser
  include Mandate

  initialize_with :user, source: :system, reason: nil, reporter: nil, flagged_question: nil, text: nil

  def call
    return if user.moderation_approved? || user.disabled?
    return if [User::IHID_USER_ID, User::SYSTEM_USER_ID].include?(user.id)
    return if user.in_purgatory? && source.to_s != "report"

    ActiveRecord::Base.transaction do
      item = Moderation::CreateItem.(user, user, source, reason:, reporter:, flagged_question:, text:)
      User::SetModerationStatus.(user, :purgatory, User.system_user, reason:) if user.moderation_none?
      item
    end
  end
end

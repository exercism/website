# A moderator approves text that Jev flagged when it replaced earlier text (see
# Moderation::CheckReplacement). The new text stays.
class Moderation::ApproveReplacement
  include Mandate

  initialize_with :item, :actor, reason: nil

  def call
    ActiveRecord::Base.transaction do
      item.close!(state: :resolved, resolution: "approved", actor:)
      ModerationAction.create!(actor:, user: item.user, subject: item, action: "edit_approved", reason:)
    end

    Moderation::NotifyModerators.()
  end
end

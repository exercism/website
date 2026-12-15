# A moderator rejects text that Jev flagged when it replaced earlier text (see
# Moderation::CheckReplacement). The earlier text goes back, and nothing else changes.
class Moderation::RejectReplacement
  include Mandate

  initialize_with :item, :actor, reason: nil

  def call
    ActiveRecord::Base.transaction do
      item.subject.moderation_restore_text!(item.replaced_text)
      item.close!(state: :resolved, resolution: "rejected", actor:)
      ModerationAction.create!(actor:, user: item.user, subject: item, action: "edit_rejected", reason:)
    end

    Moderation::NotifyModerators.()
  end
end

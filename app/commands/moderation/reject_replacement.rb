# A moderator rejects text that Jev flagged when it replaced earlier text (see
# Moderation::CheckReplacement). If the flagged text is still there, the
# earlier text goes back. If the author has changed it again since, it stays.
# Nothing else changes.
class Moderation::RejectReplacement
  include Mandate

  initialize_with :item, :actor, reason: nil

  def call
    ActiveRecord::Base.transaction do
      restore_replaced_text!
      item.close!(state: :resolved, resolution: "rejected", actor:)
      ModerationAction.create!(actor:, user: item.user, subject: item, action: "edit_rejected", reason:)
    end

    Moderation::NotifyModerators.()
  end

  private
  def restore_replaced_text!
    return unless still_flagged_text?

    item.subject.moderation_restore_text!(item.replaced_text)
  end

  def still_flagged_text? = item.subject.moderation_text == item.content_snapshot
end

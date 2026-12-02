# A moderator decides a report was wrong. The content goes back to normal
# unless another item still needs a decision.
class Moderation::DismissItem
  include Mandate

  initialize_with :item, :actor, reason: nil

  def call
    content = item.subject unless item.user_item?

    ActiveRecord::Base.transaction do
      item.close!(state: :dismissed, actor:)
      ModerationAction.create!(actor:, user: item.user, subject: item, action: "dismissed", reason:)
      content.update!(moderation_status: :none) if content&.moderation_flagged? && content.moderation_items.open_items.none?
    end

    Moderation::ReleaseNotifications.(content) if content&.moderation_none?
  end
end

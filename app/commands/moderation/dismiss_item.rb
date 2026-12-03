# A moderator decides a report was wrong. The content goes back to normal
# unless another item still needs a decision.
class Moderation::DismissItem
  include Mandate

  initialize_with :item, :actor, reason: nil

  def call
    ActiveRecord::Base.transaction do
      item.close!(state: :dismissed, actor:)
      ModerationAction.create!(actor:, user: item.user, subject: item, action: "dismissed", reason:)
    end

    Moderation::SetContentStatus.(content, :checked, actor) if clearable?
  end

  private
  memoize
  def content = item.user_item? ? nil : item.subject

  def clearable? = content&.moderation_flagged? && content.moderation_items.open_items.none?
end

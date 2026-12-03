# A moderator closes an open item about a user without approving or disabling them.
# Items about content are closed by approving or rejecting the content.
class Moderation::DismissItem
  include Mandate

  initialize_with :item, :actor, reason: nil

  def call
    ActiveRecord::Base.transaction do
      close_item!
      log_action!
    end

    notify_moderators!
  end

  private
  def close_item! = item.close!(state: :dismissed, actor:)
  def log_action! = ModerationAction.create!(actor:, user: item.user, subject: item, action: "dismissed", reason:)
  def notify_moderators! = Moderation::NotifyModerators.()
end

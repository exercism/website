# A moderator closes an open item about a user without approving or disabling them.
# Items about content are closed by approving or rejecting the content.
class Moderation::DismissItem
  include Mandate

  initialize_with :item, :actor, reason: nil

  def call
    ActiveRecord::Base.transaction do
      item.close!(state: :dismissed, actor:)
      ModerationAction.create!(actor:, user: item.user, subject: item, action: "dismissed", reason:)
    end
  end
end

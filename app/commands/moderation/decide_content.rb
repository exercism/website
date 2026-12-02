# Shared by the commands moderators use to decide on one piece of content.
# Each content type has thin subclasses of Moderation::ApproveContent and Moderation::RejectContent.
class Moderation::DecideContent
  include Mandate

  initialize_with :content, :actor, reason: nil

  def call
    ActiveRecord::Base.transaction do
      content.update!(moderation_status: status)
      content.moderation_items.open_items.find_each { |item| item.close!(state: :resolved, actor:, resolution: status.to_s) }
      ModerationAction.create!(actor:, user: content.moderation_author, subject: content, action: "content_#{status}", reason:)
    end
  end
end

class Moderation::ApproveUser
  include Mandate

  RELEASE_WINDOW = 30.days

  initialize_with :user, :actor, reason: nil

  def call
    User::SetModerationStatus.(user, :approved, actor, reason:)

    flagged_content.each { |content| content.moderation_command(:approve).(content, actor) }
    ModerationItem.open_items.where(user:).find_each { |item| item.close!(state: :resolved, actor:, resolution: "approved") }
    release_notifications
  end

  private
  def flagged_content
    Moderation.content_classes.flat_map do |klass|
      klass.where(klass.moderation_author_column => user.id, moderation_status: :flagged).to_a
    end
  end

  def release_notifications
    Moderation.content_classes.each do |klass|
      klass.where(klass.moderation_author_column => user.id, created_at: RELEASE_WINDOW.ago..).find_each do |content|
        Moderation::ReleaseNotifications.(content)
      end
    end
  end
end

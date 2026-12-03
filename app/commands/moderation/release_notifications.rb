# Sends the notifications held back while content was being checked or flagged,
# or while its author was in purgatory. The subject is a piece of content,
# or a user whose content has just been cleared.
# Only Moderation::SetContentStatus and User::SetModerationStatus call this.
class Moderation::ReleaseNotifications
  include Mandate

  initialize_with :subject

  def call
    pending_notifications.each do |notifications|
      notifications.find_each { |notification| User::Notification::Activate.(notification) }
    end
  end

  private
  def pending_notifications = subject.is_a?(User) ? notifications_for_user : [notifications_for_content]

  def notifications_for_content
    pending.where(moderated_content_type: subject.class.polymorphic_name, moderated_content_id: subject.id)
  end

  def notifications_for_user
    Moderation.content_classes.map do |klass|
      authored = klass.where(klass.moderation_author_column => subject.id).select(:id)
      pending.where(moderated_content_type: klass.polymorphic_name, moderated_content_id: authored)
    end
  end

  def pending = User::Notification.pending
end

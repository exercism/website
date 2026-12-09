# Sends the notifications held back while content was being checked or flagged,
# or while its author was in purgatory. The subject is a piece of content,
# or a user whose content has just been cleared.
class Moderation::ReleaseNotifications
  include Mandate

  initialize_with :subject

  def call
    notifications_to_release.find_each { |notification| activate!(notification) }
  end

  private
  def notifications_to_release
    case subject
    when User
      Moderation::RetrieveNotificationsAboutUser.(subject).pending
    else
      Moderation::RetrieveNotificationsAboutContent.(subject).pending
    end
  end

  def activate!(notification) = User::Notification::Activate.(notification)
end

# Sends the notifications held back while content was being checked or flagged,
# or while its author was in purgatory or disabled.
class Moderation::ReleaseNotifications
  include Mandate

  initialize_with :notifications

  def call
    notifications.pending.find_each { |notification| activate!(notification) }
  end

  private
  def activate!(notification) = User::Notification::Activate.defer(notification, wait: User::Notification::Activate::DELAY)
end

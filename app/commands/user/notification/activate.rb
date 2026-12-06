class User::Notification::Activate
  include Mandate

  # How long we wait after a notification becomes visible before emailing it.
  # If the user reads it in that time, User::SendEmail skips the email.
  EMAIL_DELAY = 10.minutes

  initialize_with :notification

  def call
    return if notification.held_for_moderation?

    notification.with_lock do
      return unless notification.pending?

      notification.update_column(:status, :unread)
    end

    NotificationsChannel.broadcast_changed!(notification.user)
    User::Notification::SendEmail.defer(notification, wait: EMAIL_DELAY)
  end
end

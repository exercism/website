class User::Notification::Activate
  include Mandate

  # How long a new or released notification waits before it shows. A reader who is
  # already on the page has it marked as read in that time, so it never pops into the dropdown.
  DELAY = 5.seconds

  # How long we wait after a notification becomes visible before emailing it.
  # If the user reads it in that time, User::SendEmail skips the email.
  EMAIL_DELAY = 10.minutes

  initialize_with :notification

  def call
    return unless activate!

    broadcast_changed!
    send_email!
  end

  private
  def activate!
    ActiveRecord::Base.transaction do
      lock_moderated_content!

      notification.with_lock do
        next false unless notification.pending?
        next false if notification.held_for_moderation?

        notification.update_column(:status, :unread)
        true
      end
    end
  end

  # A flag, or a change to the author's status, keeps these rows locked until it commits.
  # Locking them makes us wait for it, so the check above sees the flag.
  # Flagging locks the content before it holds the notifications, so we lock in the same order to avoid a deadlock.
  def lock_moderated_content!
    content = notification.moderated_content
    return unless content

    content.lock!("FOR SHARE")
    content.moderation_author&.lock!("FOR SHARE")
  end

  def broadcast_changed! = NotificationsChannel.broadcast_changed!(notification.user)
  def send_email! = User::Notification::SendEmail.defer(notification, wait: EMAIL_DELAY)
end

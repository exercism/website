# Marks the user's notifications about the page they are on as read. Pending
# notifications are marked too, so a notification made while they are already
# reading the page never shows or sends its email.
#
# If the page hides the content a notification is about because it is held
# for moderation, the user hasn't seen it, so its notification is left alone.
# Once the content is cleared, the notification shows as usual, and the next
# visit to the page marks it read.
class User::Notification::MarkRelevantAsRead
  include Mandate

  initialize_with :user, :path

  def call
    num_changed = notifications.where.not(id: held_ids).update_all(status: :read, read_at: Time.current)
    NotificationsChannel.broadcast_changed!(user) if num_changed.positive?
  end

  private
  memoize
  def notifications = user.notifications.pending_or_unread.where(path:)

  def held_ids
    notifications.where.not(moderated_content_id: nil).select { |notification| held_from_user?(notification) }.map(&:id)
  end

  def held_from_user?(notification)
    notification.held_for_moderation? &&
      notification.moderated_content.moderation_visibility_for(user) != Moderatable::VISIBLE
  end
end

# Takes back the notifications about content that has just been flagged or rejected, or about everything
# written by a user who has just gone into purgatory. The subject is that content or that user.
# Their unread notifications go back to pending, so they leave the dropdown and the scheduled
# email waits. When flagged content is cleared, Moderation::ReleaseNotifications sends them again.
# Rejected content is never cleared, so its notifications stay pending and are never emailed.
# Notifications that were already read stay as they are, and email-only notifications have no
# moderated content.
# Only Moderation::UpdateContentStatus and Moderation::UpdateUserStatus call this.
class Moderation::HoldNotifications
  include Mandate

  initialize_with :subject

  def call
    return if held.empty?

    hold!
    broadcast_changes!
  end

  private
  # A notification read between the pluck and the update stays read.
  def hold!
    User::Notification.unread.where(id: held.map(&:first)).update_all(status: :pending)
  end

  def broadcast_changes!
    User.where(id: held.map(&:last).uniq).find_each { |user| broadcast_changed!(user) }
  end

  def broadcast_changed!(user) = NotificationsChannel.broadcast_changed!(user)

  memoize
  def held = User::Notification.unread.about_moderated(subject).pluck(:id, :user_id)
end

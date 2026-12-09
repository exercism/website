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
    user_ids = hold!
    broadcast_changes!(user_ids)
  end

  private
  # One statement picks, changes and returns the rows, so a notification read at
  # the same moment is either held or left read, never half of each.
  def hold!
    User::Notification.connection.exec_query(<<~SQL.squish).rows.flatten.uniq
      UPDATE #{User::Notification.table_name}
      SET status = #{User::Notification.statuses[:pending]}, updated_at = NOW()
      WHERE id IN (#{notifications_to_hold.select(:id).to_sql})
        AND status = #{User::Notification.statuses[:unread]}
      RETURNING user_id
    SQL
  end

  def broadcast_changes!(user_ids)
    User.where(id: user_ids).find_each { |user| broadcast_changed!(user) }
  end

  def notifications_to_hold = User::Notification::RetrieveAboutModerated.(subject).unread
  def broadcast_changed!(user) = NotificationsChannel.broadcast_changed!(user)
end

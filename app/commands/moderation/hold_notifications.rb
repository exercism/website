# Once content is flagged or rejected, or its author goes into purgatory or is disabled, people shouldn't see
# notifications about it until a moderator clears it. Their unread notifications go back to pending,
# so they leave the dropdown and the email waits. Rejected content is never cleared, so its
# notifications are never released.
class Moderation::HoldNotifications
  include Mandate

  initialize_with :notifications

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
      WHERE id IN (#{notifications.unread.select(:id).to_sql})
        AND status = #{User::Notification.statuses[:unread]}
      RETURNING user_id
    SQL
  end

  # If the caller's transaction rolls back, the notifications were never held, so nobody is told.
  def broadcast_changes!(user_ids)
    ActiveRecord.after_all_transactions_commit do
      User.where(id: user_ids).find_each { |user| broadcast_changed!(user) }
    end
  end

  def broadcast_changed!(user) = NotificationsChannel.broadcast_changed!(user)
end

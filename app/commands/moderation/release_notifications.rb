# Sends the notifications that were held back while the content was being checked or flagged.
class Moderation::ReleaseNotifications
  include Mandate

  initialize_with :content

  def call
    user_ids = content.moderation_notification_user_ids
    return if user_ids.empty?

    pattern = "%#{User::Notification.sanitize_sql_like(content.to_global_id.to_s)}\"%"
    User::Notification.pending.where(user_id: user_ids).where("params LIKE ?", pattern).find_each do |notification|
      User::Notification::Activate.(notification)
    end
  end
end

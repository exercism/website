class User::Notification::MarkRelevantAsRead
  include Mandate

  initialize_with :user, :path

  def call
    num_changed = notifications_to_mark.where(path:).update_all(status: :read, read_at: Time.current)
    NotificationsChannel.broadcast_changed!(user) if num_changed.positive?
  end

  private
  def notifications_to_mark = User::Notification::RetrieveNotHeldForModeration.(user.notifications.pending_or_unread)
end

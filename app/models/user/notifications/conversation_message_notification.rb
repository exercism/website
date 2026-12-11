# Emails someone about a new message in one of their conversations. It only
# ever sends an email (see Conversation::Message::SendNotifications), because
# the profile menu's Messages item shows the unread conversations.
#
# The params hold ids and the sender's handle, not the records, so that the
# notification still loads after the message is deleted.
class User::Notifications::ConversationMessageNotification < User::Notification
  params :message_id, :conversation_id, :sender_handle

  def message = Conversation::Message.find_by(id: message_id)

  # The email waits a while after the message (see
  # Conversation::Message::SendNotifications), and goes only if the person
  # hasn't read the message by then and hasn't muted the conversation since.
  # A message deleted meanwhile sends nothing.
  def email_should_send?
    super && message.present? && Conversation::Participant.unmuted.
      where(conversation_id:, user_id:).
      where("last_read_message_id < ?", message_id).
      exists?
  end

  def url = Exercism::Routes.conversation_url(conversation_id)
  def i18n_params = { sender_handle: }

  def image_type = :avatar
  def image_url = User.find_by(handle: sender_handle)&.avatar_url
  def guard_params = "Conversation::Message##{message_id}"
end

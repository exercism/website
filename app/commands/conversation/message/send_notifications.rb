# Emails everyone in the conversation about a new message, apart from its
# author and anyone who muted the conversation. User::SendEmail checks each
# person's communication preferences.
class Conversation::Message::SendNotifications
  include Mandate

  queue_as :notifications

  initialize_with :message

  def call
    recipients.each do |user|
      User::Notification::CreateEmailOnly.(user, :conversation_message,
        message_id: message.id, conversation_id: message.conversation_id, sender_handle: message.user.handle)
    end
  end

  private
  def recipients
    User.where(id: message.conversation.participants.unmuted.where.not(user_id: message.user_id).select(:user_id))
  end
end

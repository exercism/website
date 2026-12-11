# Emails everyone in the conversation about a new message, apart from its
# author and anyone who muted the conversation. Each email waits as long as a
# bell notification's does, and goes only if the person still hasn't read the
# message by then (see User::Notifications::ConversationMessageNotification).
# User::SendEmail checks each person's communication preferences.
class Conversation::Message::SendNotifications
  include Mandate

  queue_as :notifications

  initialize_with :message

  def call
    recipients.each do |user|
      User::Notification::CreateEmailOnly.(user, :conversation_message,
        message_id: message.id, conversation_id: message.conversation_id, sender_handle: message.user.handle,
        email_delay: User::Notification::Activate::EMAIL_DELAY)
    end
  end

  private
  def recipients
    User.where(id: message.conversation.participants.unmuted.where.not(user_id: message.user_id).select(:user_id))
  end
end

# Adds a message to a conversation. The author has read their own message, so
# it doesn't count as unread for them. Everyone else gets an email, unless
# they muted the conversation or turned these emails off.
class Conversation::Message::Create
  include Mandate

  initialize_with :conversation, :user, :content_markdown

  def call
    raise ConversationNotAllowedError unless conversation.participant?(user)

    Conversation.transaction do
      create_message!
      conversation.update!(last_message_at: message.created_at)
      Conversation::MarkAsRead.(conversation, user)
    end
    send_notifications_after_commit!
    message
  end

  private
  def create_message! = message

  # If this runs inside a bigger transaction (as when Conversation::Start
  # creates the conversation), the job waits until that commits, so that it
  # can find the message.
  def send_notifications_after_commit!
    ActiveRecord.after_all_transactions_commit { Conversation::Message::SendNotifications.defer(message) }
  end

  memoize
  def message = conversation.messages.create!(user:, content_markdown:)
end

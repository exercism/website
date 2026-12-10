# Adds a message to a conversation. Everyone with a messages page open sees it
# arrive. Everyone else gets an email, unless they muted the conversation or
# turned these emails off. The author's reading
# doesn't move. Their own messages never count as unread, and they may not
# have seen every message sent before theirs.
class Conversation::Message::Create
  include Mandate

  initialize_with :conversation, :user, :content_markdown

  def call
    raise ConversationNotAllowedError unless conversation.participant?(user)

    Conversation.transaction do
      create_message!
      conversation.update!(last_message_at: message.created_at)
    end
    send_notifications_after_commit!
    ConversationsChannel.broadcast_changed!(conversation)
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

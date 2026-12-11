# Tells each person when one of their conversations changes. A new or edited
# message is serialized for each person, as the page's controller would show
# it to them, so the open conversation can add it without asking for it.
class ConversationsChannel < ApplicationCable::Channel
  def self.broadcast_changed!(conversation, change: nil, message: nil)
    conversation.users.each do |user|
      broadcast_to(user, payload(conversation, user, change, message))
    end
  end

  def self.payload(conversation, user, change, message)
    payload = { type: "conversations.changed", conversation_id: conversation.id }
    case change
    when :message_created, :message_updated
      payload.merge(change:, message: SerializeConversationMessage.(message, user))
    when :message_deleted
      payload.merge(change:, message_id: message.id)
    else
      payload
    end
  end
  private_class_method :payload

  def subscribed
    return reject unless current_user
    return reject unless Conversation.available_to?(current_user)

    stream_for current_user
  end

  def unsubscribed; end
end

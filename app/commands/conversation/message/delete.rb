# Deletes a message for everyone. The conversation stays, and its list entry
# moves to the time of the message before it.
class Conversation::Message::Delete
  include Mandate

  initialize_with :message

  def call
    conversation = message.conversation

    Conversation.transaction do
      message.destroy!
      conversation.update!(last_message_at: conversation.messages.maximum(:created_at))
    end
    Conversation::NotifyParticipants.(conversation, change: :message_deleted, message:)
  end
end

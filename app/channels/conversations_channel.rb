# Tells each person when one of their conversations changes. The message
# carries only the conversation's id, so the messages pages load the messages
# again through their controller, which decides what this person may see.
class ConversationsChannel < ApplicationCable::Channel
  def self.broadcast_changed!(conversation)
    conversation.users.each do |user|
      broadcast_to(user, { type: "conversations.changed", conversation_id: conversation.id })
    end
  end

  def subscribed
    return reject unless current_user

    stream_for current_user
  end

  def unsubscribed; end
end

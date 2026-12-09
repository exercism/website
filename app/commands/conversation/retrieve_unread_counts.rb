# How many unread messages each of the user's conversations has, as
# { conversation id => count }. Conversations with none are left out.
# Unlike the menu's count, this includes muted conversations, so that the list
# can still show what is new in them.
class Conversation::RetrieveUnreadCounts
  include Mandate

  initialize_with :user, :conversation_ids

  def call
    Conversation::Message.
      joins("INNER JOIN conversation_participants p ON p.conversation_id = conversation_messages.conversation_id").
      where(p: { user_id: user.id, conversation_id: conversation_ids }).
      where("conversation_messages.id > p.last_read_message_id").
      where.not(user_id: user.id).
      group("conversation_messages.conversation_id").
      count
  end
end

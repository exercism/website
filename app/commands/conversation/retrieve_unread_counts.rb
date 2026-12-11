# How many unread messages each of the user's conversations has, as
# { conversation id => count }. Conversations with none are left out, and so
# are muted ones, which never count as unread.
class Conversation::RetrieveUnreadCounts
  include Mandate

  initialize_with :user, :conversation_ids

  def call
    Conversation::Message.
      joins("INNER JOIN conversation_participants p ON p.conversation_id = conversation_messages.conversation_id").
      where(p: { user_id: user.id, conversation_id: conversation_ids, muted: false }).
      where("conversation_messages.id > p.last_read_message_id").
      where.not(user_id: user.id).
      group("conversation_messages.conversation_id").
      count
  end
end

# The number shown next to Messages in the profile menu: the conversations
# with messages from other people that the user hasn't read. Muted
# conversations never count as unread.
class Conversation::CountUnreadConversations
  include Mandate

  initialize_with :user

  def call
    Conversation::Message.
      joins("INNER JOIN conversation_participants p ON p.conversation_id = conversation_messages.conversation_id").
      where(p: { user_id: user.id, muted: false }).
      where("conversation_messages.id > p.last_read_message_id").
      where.not(user_id: user.id).
      distinct.
      count(:conversation_id)
  end
end

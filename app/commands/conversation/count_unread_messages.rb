# The number shown next to Messages in the profile menu: the messages from
# other people that the user hasn't read, in conversations they haven't muted.
class Conversation::CountUnreadMessages
  include Mandate

  initialize_with :user

  def call
    Conversation::Message.
      joins("INNER JOIN conversation_participants p ON p.conversation_id = conversation_messages.conversation_id").
      where(p: { user_id: user.id, muted: false }).
      where("conversation_messages.id > p.last_read_message_id").
      where.not(user_id: user.id).
      count
  end
end

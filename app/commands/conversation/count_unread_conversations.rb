# The number shown next to Messages in the profile menu: the conversations
# with messages from other people that the user hasn't read. Muted
# conversations never count as unread.
#
# Every signed-in page shows the menu, so each conversation stops at its first
# unread message, found through the (conversation_id, id) index.
class Conversation::CountUnreadConversations
  include Mandate

  initialize_with :user

  def call
    Conversation::Participant.
      where(user_id: user.id, muted: false).
      where(<<~SQL.squish, user.id).
        EXISTS (
          SELECT 1 FROM conversation_messages m
          WHERE m.conversation_id = conversation_participants.conversation_id
          AND m.id > conversation_participants.last_read_message_id
          AND m.user_id <> ?
        )
      SQL
      count
  end
end

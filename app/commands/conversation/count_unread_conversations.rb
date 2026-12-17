class Conversation::CountUnreadConversations
  include Mandate

  initialize_with :user

  # Every signed-in page runs this, so each conversation stops at its first unread message.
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

# Conversation.participants_key_for now gives a digest of the ids, so that a
# large group's key fits in the unique index. This rewrites the keys of the
# conversations already made in development.
class DigestConversationParticipantsKeys < ActiveRecord::Migration[7.2]
  def up
    return if Rails.env.production?

    execute <<~SQL
      UPDATE conversations
      SET participants_key = encode(sha256(convert_to(keys.ids, 'UTF8')), 'hex')
      FROM (
        SELECT conversation_id, string_agg(user_id::text, ',' ORDER BY user_id) AS ids
        FROM conversation_participants
        GROUP BY conversation_id
      ) keys
      WHERE keys.conversation_id = conversations.id
    SQL
  end

  def down; end
end

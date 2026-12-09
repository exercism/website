# Marks every message in the conversation as read for this person. The mark
# only moves forwards, so an old page can't mark newer messages unread.
class Conversation::MarkAsRead
  include Mandate

  initialize_with :conversation, :user

  def call
    latest_id = conversation.messages.maximum(:id)
    return if latest_id.nil?

    conversation.participants.
      where(user:).
      where("last_read_message_id < ?", latest_id).
      update_all(last_read_message_id: latest_id, updated_at: Time.current)
  end
end

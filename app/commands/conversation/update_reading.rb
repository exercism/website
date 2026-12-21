class Conversation::UpdateReading
  include Mandate

  initialize_with :conversation, :user, :message_id

  def call
    conversation.participants.
      where(user:).
      where("last_read_message_id < ?", read_up_to).
      update_all(last_read_message_id: read_up_to, updated_at: Time.current)
  end

  private
  memoize
  def read_up_to = id.clamp(0, conversation.messages.maximum(:id) || 0)

  # Anything other than a number, such as a list, reads nothing.
  def id = message_id.is_a?(Integer) || message_id.is_a?(String) ? message_id.to_i : 0
end

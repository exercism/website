# A muted conversation sends no emails and never counts as unread.
class Conversation::Mute
  include Mandate

  initialize_with :conversation, :user

  # Mutes the conversation for this participant
  def call = conversation.participants.where(user:).update_all(muted: true, updated_at: Time.current)
end

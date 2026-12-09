class Conversation::Unmute
  include Mandate

  initialize_with :conversation, :user

  def call = conversation.participants.where(user:).update_all(muted: false, updated_at: Time.current)
end

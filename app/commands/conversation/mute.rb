# A muted conversation sends no emails and adds nothing to the unread count.
class Conversation::Mute
  include Mandate

  initialize_with :conversation, :user

  def call = conversation.participants.where(user:).update_all(muted: true, updated_at: Time.current)
end

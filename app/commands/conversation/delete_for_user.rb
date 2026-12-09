# Deletes every conversation the user is in, for everyone in it, when the
# user's account is reset or deleted. Imported conversations can hold
# messages from people who later left them, so their messages go too.
class Conversation::DeleteForUser
  include Mandate

  initialize_with :user

  def call
    Conversation.where(id: user.conversation_participants.select(:conversation_id)).destroy_all
    # Destroying each message destroys its references to uploaded images.
    Conversation::Message.where(user:).destroy_all
  end
end

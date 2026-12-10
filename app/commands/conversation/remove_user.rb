# Takes a user out of their conversations when their account is reset or
# deleted. Their messages go, and everyone else keeps the conversation and
# their own messages in it. Imported conversations can hold messages from
# people who later left them, so those messages go too.
class Conversation::RemoveUser
  include Mandate

  initialize_with :user

  def call
    conversations.each do |conversation|
      Conversation.transaction do
        conversation.lock!
        remove_from!(conversation)
      end
    end
  end

  private
  memoize
  def conversations
    Conversation.where(id: user.conversation_participants.select(:conversation_id)).
      or(Conversation.where(id: Conversation::Message.where(user:).select(:conversation_id))).
      to_a
  end

  def remove_from!(conversation)
    # Destroying each message destroys its references to uploaded images.
    conversation.messages.where(user:).destroy_all
    conversation.participants.where(user:).delete_all

    # Nothing is left to read.
    return conversation.destroy! unless conversation.messages.exists?

    conversation.update!(
      participants_key: participants_key_for(conversation),
      last_message_at: conversation.messages.maximum(:created_at)
    )
    Conversation::NotifyParticipants.(conversation)
  end

  # The people left keep the key for their set, so starting a conversation
  # with them finds this one, unless they already have another.
  def participants_key_for(conversation)
    key = Conversation.participants_key_for(conversation.participants.pluck(:user_id))
    return key unless Conversation.where(participants_key: key).where.not(id: conversation.id).exists?

    # The key can't be the digest of any set of people.
    "#{key}-#{conversation.id}"
  end
end

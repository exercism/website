class Conversation::RemoveUser
  include Mandate

  initialize_with :user

  def call
    conversations.each { |conversation| conversation.with_lock { remove_from!(conversation) } }
  end

  private
  # Include the conversations with the user's messages, because imported ones can hold messages from people who left.
  memoize
  def conversations
    Conversation.where(id: user.conversation_participants.select(:conversation_id)).
      or(Conversation.where(id: Conversation::Message.where(user:).select(:conversation_id))).
      to_a
  end

  def remove_from!(conversation)
    # Destroy each message, so its uploaded image references are destroyed too.
    conversation.messages.where(user:).destroy_all
    conversation.participants.where(user:).delete_all

    return conversation.destroy! unless conversation.messages.exists?

    conversation.update!(
      participants_key: participants_key_for(conversation),
      last_message_at: conversation.messages.maximum(:created_at)
    )
    Conversation::NotifyParticipants.(conversation)
  end

  def participants_key_for(conversation)
    key = Conversation::DetermineParticipantsKey.(conversation.participants.pluck(:user_id))
    return key unless Conversation.where(participants_key: key).where.not(id: conversation.id).exists?

    # Add the conversation's id, so the key can't be the digest of any set of people.
    "#{key}-#{conversation.id}"
  end
end

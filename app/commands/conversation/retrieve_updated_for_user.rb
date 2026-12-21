class Conversation::RetrieveUpdatedForUser
  include Mandate

  initialize_with :user, since: nil, limit: 100

  def call
    conversations = user.conversations.where.not(last_message_at: nil)
    conversations = conversations.where("conversations.last_message_at > ?", since) if since
    conversations.
      includes(:participants, users: :profile).
      order(:last_message_at, :id).
      limit(limit).
      to_a
  end
end

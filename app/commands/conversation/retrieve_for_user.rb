# The user's conversations, newest message first.
class Conversation::RetrieveForUser
  include Mandate

  initialize_with :user

  def call
    user.conversations.
      includes(:participants, users: :profile).
      order(Arel.sql("conversations.last_message_at DESC NULLS LAST"), id: :desc)
  end
end

# A page of the user's conversations, newest message first. To read on, pass
# the last conversation of the page before as after.
class Conversation::RetrieveForUser
  include Mandate

  PER_PAGE = 30

  # A conversation with no messages sorts last.
  SORT_TIME = "COALESCE(conversations.last_message_at, '-infinity')".freeze
  private_constant :SORT_TIME

  initialize_with :user, after: nil, limit: PER_PAGE

  def call
    conversations = user.conversations.
      includes(:participants, users: :profile).
      order(Arel.sql("#{SORT_TIME} DESC"), id: :desc).
      limit(limit)
    return conversations unless after

    conversations.where("(#{SORT_TIME}, conversations.id) < (?, ?)", after.last_message_at || "-infinity", after.id)
  end
end

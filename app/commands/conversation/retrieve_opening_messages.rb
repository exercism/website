# The messages a conversation opens with: the latest page, or more if the
# viewer has more new messages than that, so that the page can open on the
# first new one with a few before it. Up to MAX_MESSAGES, after which the
# page opens on the earliest of them.
class Conversation::RetrieveOpeningMessages
  include Mandate

  MAX_MESSAGES = 200
  # How many messages show before the first new one.
  CONTEXT = 5

  initialize_with :conversation, :viewer, :last_read_message_id

  def call = Conversation::RetrieveMessages.(conversation, limit:)

  private
  def limit = (new_count + CONTEXT).clamp(Conversation::RetrieveMessages::PER_PAGE, MAX_MESSAGES)

  def new_count
    first_new_id = conversation.messages.
      where("id > ?", last_read_message_id).
      where.not(user: viewer).
      minimum(:id)
    return 0 unless first_new_id

    conversation.messages.where("id >= ?", first_new_id).count
  end
end

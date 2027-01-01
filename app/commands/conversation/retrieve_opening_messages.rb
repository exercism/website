class Conversation::RetrieveOpeningMessages
  include Mandate

  MAX_MESSAGES = 200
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

class Conversation::Message::Create
  include Mandate

  initialize_with :conversation, :user, :content_markdown

  def call
    raise ConversationNotAllowedError unless conversation.participant?(user)

    Conversation.transaction do
      create_message!
      conversation.update!(last_message_at: message.created_at)
    end
    queue_jobs_after_commit!
    Conversation::NotifyParticipants.(conversation, change: :message_created, message:)
    message
  end

  private
  def create_message! = message

  # Inside Conversation::Start's transaction, the jobs must wait for the commit to find the message.
  def queue_jobs_after_commit!
    ActiveRecord.after_all_transactions_commit do
      Conversation::Message::SendNotifications.defer(message)
      LinkTitle::FetchForContent.defer(message)
    end
  end

  memoize
  def message = conversation.messages.create!(user:, content_markdown:)
end

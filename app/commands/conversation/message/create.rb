# Adds a message to a conversation. Everyone with a messages page open sees it
# arrive. Ten minutes later, everyone else who hasn't read it by then gets an
# email, unless they muted the conversation or turned these emails off (see
# Conversation::Message::SendNotifications). The author's reading doesn't
# move. Their own messages never count as unread, and they may not have seen
# every message sent before theirs.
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

  # If this runs inside a bigger transaction (as when Conversation::Start
  # creates the conversation), the jobs wait until that commits, so that they
  # can find the message.
  def queue_jobs_after_commit!
    ActiveRecord.after_all_transactions_commit do
      Conversation::Message::SendNotifications.defer(message)
      message.fetch_link_titles_later
    end
  end

  memoize
  def message = conversation.messages.create!(user:, content_markdown:)
end

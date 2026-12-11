class Conversation::Message::Update
  include Mandate

  initialize_with :message, :content_markdown

  def call
    return message if content_markdown == message.content_markdown

    message.update!(content_markdown:, edited_at: Time.current)
    Conversation::NotifyParticipants.(message.conversation, change: :message_updated, message:)
    message.fetch_link_titles_later
    message
  end
end

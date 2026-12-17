class Conversation::Message::Update
  include Mandate

  initialize_with :message, :content_markdown

  def call
    return message if content_markdown == message.content_markdown

    message.update!(content_markdown:, edited_at: Time.current)
    Conversation::NotifyParticipants.(message.conversation, change: :message_updated, message:)
    fetch_link_titles!
    message
  end

  private
  def fetch_link_titles!
    return unless message.content_markdown.match?(LinkTitle::FetchForContent::LINK)

    LinkTitle::FetchForContent.defer(message)
  end
end

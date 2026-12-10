class Conversation::Message::Update
  include Mandate

  initialize_with :message, :content_markdown

  def call
    return message if content_markdown == message.content_markdown

    message.update!(content_markdown:, edited_at: Time.current)
    ConversationsChannel.broadcast_changed!(message.conversation)
    message
  end
end

# A message, as the conversation page shows it to the viewer. Only the
# viewer's own messages have links to edit and delete them.
class SerializeConversationMessage
  include Mandate

  initialize_with :message, :viewer

  def call
    {
      id: message.id,
      author: SerializeConversationUser.(message.user),
      content_markdown: own? ? message.content_markdown : nil,
      content_html: message.content_html,
      created_at: message.created_at.iso8601,
      edited_at: message.edited_at&.iso8601,
      is_own: own?,
      links: own? ? { self: Exercism::Routes.api_conversation_message_path(message.conversation_id, message) } : nil
    }
  end

  private
  def own? = message.user_id == viewer.id
end

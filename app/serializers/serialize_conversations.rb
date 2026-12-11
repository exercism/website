# The viewer's conversations for the list on /messages. Each one has the
# other people in it, the latest message as a short excerpt, and how many
# messages it has and how many of them the viewer hasn't read. A muted
# conversation has no unread messages.
class SerializeConversations
  include Mandate

  EXCERPT_LENGTH = 120

  initialize_with :conversations, :viewer

  def call
    conversations.map do |conversation|
      participant = conversation.participants.find { |p| p.user_id == viewer.id }

      {
        id: conversation.id,
        people: SerializeConversationUsers.(conversation.users.reject { |user| user.id == viewer.id }.sort_by(&:handle)),
        latest_message: latest_message(conversation),
        last_message_at: conversation.last_message_at&.iso8601,
        message_count: message_counts.fetch(conversation.id, 0),
        unread_count: unread_counts.fetch(conversation.id, 0),
        is_muted: participant&.muted || false,
        links: { self: Exercism::Routes.conversation_path(conversation) }
      }
    end
  end

  private
  def latest_message(conversation)
    message = latest_messages[conversation.id]
    return nil unless message

    { author_handle: message.user.handle, excerpt: excerpt(message) }
  end

  def excerpt(message)
    text = Nokogiri::HTML.fragment(message.content_html).text.squish
    text.truncate(EXCERPT_LENGTH, separator: " ")
  end

  memoize
  def conversation_ids = conversations.map(&:id)

  # How many messages each conversation has, in one query.
  memoize
  def message_counts = Conversation::Message.where(conversation_id: conversation_ids).group(:conversation_id).count

  memoize
  def unread_counts = Conversation::RetrieveUnreadCounts.(viewer, conversation_ids)

  # The newest message in each conversation, in one query.
  memoize
  def latest_messages
    Conversation::Message.
      select("DISTINCT ON (conversation_id) conversation_messages.*").
      where(conversation_id: conversation_ids).
      order(:conversation_id, id: :desc).
      includes(:user).
      index_by(&:conversation_id)
  end
end

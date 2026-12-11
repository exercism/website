# One conversation and its latest messages, with the reply box at the bottom
# (pages/Conversations/Show.tsx). The page loads earlier messages from the API
# as the reader scrolls up. last_read_message_id is where the viewer had
# read up to before this visit, so the page can mark the messages that are new
# to them. The page moves it on as messages come on screen.
class Inertia::Conversations::Show < Inertia::Conversations::Page
  component "Conversations/Show"

  def initialize(user, conversation, last_read_message_id:)
    super(user)

    @conversation = conversation
    @last_read_message_id = last_read_message_id
  end

  def props
    {
      **super,
      conversation: computed { serialize_conversation },
      messages: computed { SerializeConversationMessages.(opening_messages, user) },
      has_earlier_messages: computed { earlier_messages? },
      last_read_message_id:,
      viewer_handle: user.handle
    }
  end

  def meta_params = { handles: people.map { |person| "@#{person.handle}" }.to_sentence }

  private
  attr_reader :conversation, :last_read_message_id

  def serialize_conversation
    {
      id: conversation.id,
      people: SerializeConversationUsers.(people),
      is_muted: conversation.participants.find_by(user:)&.muted || false,
      message_count: conversation.messages.count,
      starter:,
      links: {
        index: helpers.conversations_path,
        messages: helpers.api_conversation_messages_path(conversation),
        mute: helpers.api_conversation_mute_path(conversation),
        reading: helpers.api_conversation_reading_path(conversation)
      }
    }
  end

  memoize
  def opening_messages = Conversation::RetrieveOpeningMessages.(conversation, user, last_read_message_id)

  def earlier_messages?
    opening_messages.any? && conversation.messages.where("id < ?", opening_messages.first.id).exists?
  end

  # Who started the conversation, and when: the first message there is.
  def starter
    message = conversation.messages.includes(:user).order(:id).first
    return nil unless message

    { author: SerializeConversationUser.(message.user), created_at: message.created_at.iso8601 }
  end

  memoize
  def people = conversation.users.includes(:profile).where.not(id: user.id).order(:handle).to_a
end

# One conversation and all its messages, with the reply box at the bottom
# (pages/Conversations/Show.tsx). last_read_message_id is where the viewer had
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
      messages: computed { SerializeConversationMessages.(conversation.messages.order(:id), user) },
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
      links: {
        index: helpers.conversations_path,
        messages: helpers.api_conversation_messages_path(conversation),
        mute: helpers.api_conversation_mute_path(conversation),
        reading: helpers.api_conversation_reading_path(conversation)
      }
    }
  end

  memoize
  def people = conversation.users.includes(:profile).where.not(id: user.id).order(:handle).to_a
end

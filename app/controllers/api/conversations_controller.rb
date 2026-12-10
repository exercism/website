class API::ConversationsController < API::Conversations::BaseController
  # The list on the messages pages loads the next page as the reader scrolls
  # down it, passing the id of the last conversation it has as after.
  def index
    after = current_user.conversations.find_by(id: params[:after]) if params[:after].present?
    conversations = Conversation::RetrieveForUser.(current_user, after:, limit: Conversation::RetrieveForUser::PER_PAGE + 1).to_a

    render json: {
      conversations: SerializeConversations.(conversations.first(Conversation::RetrieveForUser::PER_PAGE), current_user),
      meta: { has_more: conversations.size > Conversation::RetrieveForUser::PER_PAGE }
    }
  end

  # One conversation as the list shows it, for the list to update after a
  # change.
  def show
    conversation = Conversation.includes(:participants, users: :profile).find_by(id: params[:id])
    return render_404(:conversation_not_found) unless conversation&.participant?(current_user)

    render json: { conversation: SerializeConversations.([conversation], current_user).first }
  end

  # The people the user can start a conversation with, by the start of their
  # handle. The page waits for a pause in typing before it asks.
  def recipients
    users = Conversation::SearchRecipients.(current_user, params[:q])
    render json: { users: SerializeConversationUsers.(users) }
  end

  # The conversation the user already has with exactly these people, or null,
  # so the new conversation form can offer to open it.
  def existing
    conversation = Conversation.includes(:participants, users: :profile).
      find_by(participants_key: Conversation.participants_key_for([current_user, *people]))
    conversation = nil unless people.size == handles.size && conversation&.participant?(current_user)

    render json: { conversation: conversation && SerializeConversations.([conversation], current_user).first }
  end

  # Starts a conversation with the first message, or adds the message to the
  # conversation these people already have.
  def create
    return render_400(:conversation_recipients_not_found) if people.size != handles.size

    conversation = Conversation::Start.(current_user, people, params[:content_markdown].to_s)
    render json: { conversation: { id: conversation.id, links: { self: Exercism::Routes.conversation_path(conversation) } } },
      status: :created
  end

  private
  # Handles ignore case, so "Alice" and "alice" are one person.
  def handles = Array(params[:handles]).map { |handle| handle.to_s.downcase }.uniq

  memoize
  def people = User.where(handle: handles).to_a
end

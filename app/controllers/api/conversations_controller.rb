class API::ConversationsController < API::Conversations::BaseController
  MAX_LIMIT = 100

  # The conversations with a message after `updated_since` (an ISO 8601 time),
  # oldest message first, for the automation to notice new messages. To read
  # on, the caller passes meta.next_updated_since as the next updated_since.
  # Reading them never marks anything as read.
  def index
    since = parse_time(params[:updated_since])
    return render_400(:conversation_invalid_time) if params[:updated_since].present? && since.nil?

    conversations = Conversation::RetrieveUpdatedForUser.(current_user, since:, limit: index_limit + 1)
    more = conversations.size > index_limit
    conversations = conversations.first(index_limit)
    next_since = conversations.last&.last_message_at || since

    render json: {
      conversations: SerializeConversations.(conversations, current_user),
      meta: { next_updated_since: next_since&.iso8601(6), has_more: more }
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

  # Starts a conversation with the first message, or adds the message to the
  # conversation these people already have.
  def create
    return render_400(:conversation_recipients_not_found) if people.size != handles.size

    conversation = Conversation::Start.(current_user, people, params[:content_markdown].to_s)
    render json: { conversation: { id: conversation.id, links: { self: Exercism::Routes.conversation_path(conversation) } } },
      status: :created
  end

  private
  def index_limit = params[:limit].present? ? params[:limit].to_s.to_i.clamp(1, MAX_LIMIT) : MAX_LIMIT

  def parse_time(value)
    Time.iso8601(value) if value.is_a?(String) && value.present?
  rescue ArgumentError
    nil
  end

  # Handles ignore case, so "Alice" and "alice" are one person.
  def handles = Array(params[:handles]).map { |handle| handle.to_s.downcase }.uniq

  memoize
  def people = User.where(handle: handles).to_a
end

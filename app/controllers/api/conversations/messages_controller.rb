class API::Conversations::MessagesController < API::Conversations::BaseController
  before_action :use_conversation!
  before_action :use_own_message!, only: %i[update destroy]

  # Jump to top asks for more at once, to reach the first message.
  MAX_LIMIT = 500

  # The conversation page asks for the messages before its first one as the
  # reader scrolls up (before), and for the ones after its last one when it
  # catches up (after).
  def index
    messages = Conversation::RetrieveMessages.(@conversation, before: params[:before].presence, after: params[:after].presence,
      limit: limit + 1)
    more = messages.size > limit
    messages = params[:after].present? ? messages.first(limit) : messages.last(limit)

    render json: {
      messages: SerializeConversationMessages.(messages, current_user),
      meta: { has_more: more }
    }
  end

  def create
    message = Conversation::Message::Create.(@conversation, current_user, params[:content_markdown].to_s)
    render json: { message: SerializeConversationMessage.(message, current_user) }, status: :created
  end

  def update
    message = Conversation::Message::Update.(@message, params[:content_markdown].to_s)
    render json: { message: SerializeConversationMessage.(message, current_user) }
  end

  def destroy
    Conversation::Message::Delete.(@message)
    render json: {}
  end

  private
  def limit
    return Conversation::RetrieveMessages::PER_PAGE if params[:limit].blank?

    params[:limit].to_s.to_i.clamp(1, MAX_LIMIT)
  end

  # People can only edit and delete their own messages.
  def use_own_message!
    @message = @conversation.messages.find_by(id: params[:id])
    return render_404(:conversation_message_not_found) unless @message

    render_403(:conversation_message_not_own) unless @message.user_id == current_user.id
  end
end

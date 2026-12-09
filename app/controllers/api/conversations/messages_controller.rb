class API::Conversations::MessagesController < API::Conversations::BaseController
  before_action :use_conversation!
  before_action :use_own_message!, only: %i[update destroy]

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
  # People can only edit and delete their own messages.
  def use_own_message!
    @message = @conversation.messages.find_by(id: params[:id])
    return render_404(:conversation_message_not_found) unless @message

    render_403(:conversation_message_not_own) unless @message.user_id == current_user.id
  end
end

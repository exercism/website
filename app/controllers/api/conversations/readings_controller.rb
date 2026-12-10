# Called by the conversation page as messages come on screen. It returns the
# Messages count for the profile menu, which the page updates without a reload.
class API::Conversations::ReadingsController < API::Conversations::BaseController
  before_action :use_conversation!

  def update
    Conversation::UpdateReading.(@conversation, current_user, params[:message_id])

    render json: { unread_conversations_count: Conversation::CountUnreadConversations.(current_user) }
  end
end

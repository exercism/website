class API::Conversations::MutesController < API::Conversations::BaseController
  before_action :use_conversation!

  def create
    Conversation::Mute.(@conversation, current_user)
    render json: { muted: true }
  end

  def destroy
    Conversation::Unmute.(@conversation, current_user)
    render json: { muted: false }
  end
end

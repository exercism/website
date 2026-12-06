# The writes behind the moderation pages. Each action answers with a message for the moderator.
class API::Moderation::BaseController < API::BaseController
  before_action :ensure_moderator!

  private
  def ensure_moderator!
    return if current_user&.moderator?

    render_403
  end

  def render_message(message) = render json: { message: }

  # Another moderator got there first. The page tells the moderator, and shows them the current state.
  def render_already_handled = render_error(409, :moderation_already_handled)
end

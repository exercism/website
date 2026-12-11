# The base for the private messages endpoints. Every write the messages pages
# make comes through here. A conversation that the user isn't in is reported
# as missing, so that its existence stays private.
class API::Conversations::BaseController < API::BaseController
  prepend_before_action :disable_caching!
  prepend_before_action :ensure_messages_available!

  rescue_from ActiveRecord::RecordInvalid do |e|
    render_400(:failed_validations, errors: e.record.errors.as_json)
  end
  rescue_from(ConversationNotAllowedError) { render_403(:conversation_not_allowed) }

  private
  # This runs before authentication, so that a signed-out request gets the
  # same 404 as anyone else's, so it finds the user from the token itself.
  def ensure_messages_available!
    authenticate_user
    render_404 unless Conversation.available_to?(current_user)
  end

  def use_conversation!
    @conversation = Conversation.find_by(id: params[:conversation_id])
    render_404(:conversation_not_found) unless @conversation&.participant?(current_user)
  end

  def disable_caching!
    response.headers["Cache-Control"] = "private, no-store"
  end
end

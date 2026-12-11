# Private messages, at /messages. A message is read once it has been on the
# viewer's screen, which the conversation page reports to
# API::Conversations::ReadingsController. Every write goes to
# API::ConversationsController and the controllers beside it.
class ConversationsController < ApplicationController
  # Before authentication, so that a signed-out visitor gets the same 404 as
  # anyone else, and isn't sent to sign in.
  prepend_before_action :ensure_messages_available!
  before_action :use_conversation!, only: :show

  def index
    render inertia_page: Inertia::Conversations::Index.new(current_user)
  end

  def show
    last_read_message_id = @conversation.participants.find_by(user: current_user).last_read_message_id
    render inertia_page: Inertia::Conversations::Show.new(current_user, @conversation, last_read_message_id:)
  end

  private
  def ensure_messages_available!
    render_404 unless Conversation.available_to?(current_user)
  end

  # A conversation the user isn't in is reported as missing, so that its
  # existence stays private.
  def use_conversation!
    @conversation = Conversation.find_by(id: params[:id])
    render_404 unless @conversation&.participant?(current_user)
  end
end

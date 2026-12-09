# Private messages, at /messages. Opening a conversation marks its messages
# as read. Every write goes to API::ConversationsController and the
# controllers beside it.
class ConversationsController < ApplicationController
  before_action :use_conversation!, only: :show

  def index
    render inertia_page: Inertia::Conversations::Index.new(current_user)
  end

  def show
    last_read_message_id = @conversation.participants.find_by(user: current_user).last_read_message_id
    Conversation::MarkAsRead.(@conversation, current_user)

    render inertia_page: Inertia::Conversations::Show.new(current_user, @conversation, last_read_message_id:)
  end

  private
  # A conversation the user isn't in is reported as missing, so that its
  # existence stays private.
  def use_conversation!
    @conversation = Conversation.find_by(id: params[:id])
    render_404 unless @conversation&.participant?(current_user)
  end
end

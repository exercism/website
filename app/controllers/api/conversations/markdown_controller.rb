# Renders the New conversation preview with the same rules as a saved message.
class API::Conversations::MarkdownController < API::Conversations::BaseController
  # The composer calls this as the user types, so it has its own allowance
  # in place of the site-wide one.
  skip_before_action :rate_limit_for_user!
  rate_limit_for_user :conversation_preview, max: 120, within: 1.minute

  def preview
    markdown = params[:content_markdown].to_s
    return render_400(:conversation_preview_too_long) if markdown.length > Conversation::Message::MAX_LENGTH

    render json: { html: Markdown::ParseForConversations.(markdown) }
  end
end

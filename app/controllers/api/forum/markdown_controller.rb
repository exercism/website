# Renders the composer's preview with the same options as a saved post.
class API::Forum::MarkdownController < API::Forum::BaseController
  # The composer calls this as the user types, so it has its own allowance
  # in place of the site-wide one.
  skip_before_action :rate_limit_for_user!
  rate_limit_for_user :forum_preview, max: 120, within: 1.minute

  def preview
    markdown = string_param(:content_markdown).to_s
    return render_400(:forum_preview_too_long) if markdown.length > ::Forum::Post::MAX_LENGTH

    render json: { html: ::Forum::Post::RenderMarkdown.(markdown) }
  end
end

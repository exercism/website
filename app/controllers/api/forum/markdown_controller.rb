# Renders the composer's preview with the same options as a saved post.
class API::Forum::MarkdownController < API::Forum::BaseController
  def preview
    render json: { html: ::Forum::Post.render_markdown(params[:content_markdown]) }
  end
end

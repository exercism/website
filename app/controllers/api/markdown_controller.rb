class API::MarkdownController < API::BaseController
  # A preview names what is being written, so it renders with the same
  # options as the model field that will store it.
  RENDERERS = {
    "mentor_discussion_post" => ["Mentor::DiscussionPost", :content],
    "mentor_request_comment" => ["Mentor::Request", :comment],
    "representation_feedback" => ["Exercise::Representation", :feedback]
  }.freeze

  def parse
    return render_400(:invalid_renderer) if params[:renderer].present? && !RENDERERS.key?(params[:renderer])

    html = Markdown::Parse.(params[:markdown].to_s, **parse_options)
    render json: { html: }
  end

  private
  def parse_options
    return renderer_options(*RENDERERS[params[:renderer]]) if params[:renderer].present?

    (params.permit!.to_hash.with_indifferent_access[:parse_options] || {}).symbolize_keys
  end

  def renderer_options(model, field) = model.constantize.markdown_field_options.fetch(field)
end

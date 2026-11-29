class API::Forum::DraftsController < API::Forum::BaseController
  # The composer saves drafts as the user types, so saving has its own allowance
  # in place of the site-wide one. Reading a draft shares the allowance that the
  # forum's other reads have.
  skip_before_action :rate_limit_for_user!, only: %i[show update]
  rate_limit_for_user :forum_drafts, max: 120, within: 1.minute, only: :update
  rate_limit_for_user :forum_reads, max: 300, within: 1.minute, only: :show
  before_action :ensure_valid_key!

  def show
    draft = ::Forum::Draft.find_by(user: current_user, key: params[:key])
    return render_404(:forum_draft_not_found) if draft.nil?

    render json: { draft: ::Forum::SerializeDraft.(draft) }
  end

  def update
    draft = ::Forum::Draft::Save.(current_user, params[:key], draft_params)
    render json: { draft: ::Forum::SerializeDraft.(draft) }
  end

  def destroy
    ::Forum::Draft.where(user: current_user, key: params[:key]).delete_all
    render json: {}
  end

  private
  def ensure_valid_key!
    render_400(:forum_invalid_draft_key) unless ::Forum::Draft::KEY_FORMAT.match?(params[:key].to_s)
  end

  def draft_params = params.permit(:title, :category_id, :content_markdown, tag_names: [])
end

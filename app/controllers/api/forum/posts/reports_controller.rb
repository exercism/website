# A user reports a post to the moderators. Moderation decides who can report and
# what the report does (see Moderation::ReportContent).
class API::Forum::Posts::ReportsController < API::Forum::BaseController
  before_action :use_post!
  # Nobody can report what was deleted.
  before_action -> { render_404(:forum_post_not_found) if @post.deleted? || @post.thread.deleted? }

  # The post comes back as the reporter now sees it. If the report flagged it,
  # or put its author in purgatory, it is pending moderation.
  def create
    ::Moderation::ReportContent.(@post, current_user, params[:reason].presence)
    render json: { post: ::Forum::SerializePost.(@post.reload, current_user) }
  rescue ::Moderation::ReportContent::NotAllowed => e
    render_error(403, :forum_post_not_reportable, message: e.message)
  rescue ::Moderation::ReportContent::DailyLimitReached => e
    render_error(403, :forum_report_limit_reached, message: e.message)
  end
end

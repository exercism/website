class API::Forum::Posts::RevisionsController < API::Forum::BaseController
  # The forum's front-end makes several of these reads on every page, so they
  # share one allowance in place of the site-wide one.
  skip_before_action :rate_limit_for_user!
  rate_limit_for_user :forum_reads, max: 300, within: 1.minute
  # Users who haven't onboarded can read the forum and like posts.
  skip_before_action :ensure_onboarded!
  before_action :use_post!

  def index
    render json: { revisions: ::Forum::SerializePostRevisions.(@post.revisions) }
  end
end

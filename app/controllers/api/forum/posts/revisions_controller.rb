class API::Forum::Posts::RevisionsController < API::Forum::BaseController
  # Users who haven't onboarded can read the forum and like posts.
  skip_before_action :ensure_onboarded!
  before_action :use_post!

  def index
    render json: { revisions: ::Forum::SerializePostRevisions.(@post.revisions) }
  end
end

class API::Forum::Posts::RevisionsController < API::Forum::BaseController
  before_action :use_post!

  def index
    render json: { revisions: ::Forum::SerializePostRevisions.(@post.revisions) }
  end
end

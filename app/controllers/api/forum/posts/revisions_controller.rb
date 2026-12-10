# Anyone who can read a post can read its edit history, signed out included,
# as on Discourse. Threads in categories the user can't see, and a deleted
# opening post, are a 404.
class API::Forum::Posts::RevisionsController < API::Forum::BaseController
  skip_before_action :authenticate_user!
  skip_before_action :ensure_onboarded!
  before_action :authenticate_user
  before_action :use_post!

  def index
    render json: { revisions: ::Forum::SerializePostRevisions.(@post.revisions) }
  end
end

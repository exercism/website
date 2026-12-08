class Moderation::ReviewPostsController < Moderation::BaseController
  def index
    render inertia_page: Inertia::Moderation::ReviewPosts.new(current_user, controller_path)
  end
end

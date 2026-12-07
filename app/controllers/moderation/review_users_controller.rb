class Moderation::ReviewUsersController < Moderation::BaseController
  def index
    render inertia_page: Inertia::Moderation::ReviewUsers.new(current_user, controller_path)
  end
end

class Moderation::UsersController < Moderation::BaseController
  def index
    render inertia_page: Inertia::Moderation::Users.new(
      current_user, controller_path,
      page: params[:page], sort: params[:sort], dir: params[:dir], criteria: params[:criteria]
    )
  end
end

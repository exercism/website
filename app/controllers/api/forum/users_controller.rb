class API::Forum::UsersController < API::Forum::BaseController
  def autocomplete
    users = ::Forum::SearchUsers.(params[:q])
    render json: { users: users.map { |user| ::Forum::SerializeAuthor.(user) } }
  end
end

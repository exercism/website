class API::Forum::UsersController < API::Forum::BaseController
  # The composer calls this as the user types, so it has its own allowance
  # in place of the site-wide one.
  skip_before_action :rate_limit_for_user!
  rate_limit_for_user :forum_autocomplete, max: 120, within: 1.minute
  def autocomplete
    users = ::Forum::SearchUsers.(params[:q])
    render json: { users: users.map { |user| ::Forum::SerializeAuthor.(user) } }
  end
end

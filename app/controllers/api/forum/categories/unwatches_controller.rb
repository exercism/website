# Stopping a category watch from the modal that a forum email's Unwatch link
# opens on the thread page (see Inertia::Forum::Thread). The person may not be
# signed in, so the token from the email says who they are, and it must name
# this category.
class API::Forum::Categories::UnwatchesController < API::Forum::BaseController
  skip_before_action :authenticate_user!
  skip_before_action :ensure_onboarded!
  before_action :use_unwatch_token!

  def update
    ::Forum::Category::Unwatch.(@token.category, @token.user, filter: @token.filter)
    render json: { is_watching: false }
  end

  private
  def use_unwatch_token!
    @token = ::Forum::UnwatchToken.read(params[:token])
    render_404(:forum_unwatch_token_invalid) unless @token&.category&.key == params[:category_id]
  end
end

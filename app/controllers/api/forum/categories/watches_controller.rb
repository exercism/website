# Watching a category, and stopping. See Forum::CategoryWatch.
class API::Forum::Categories::WatchesController < API::Forum::BaseController
  before_action :use_category!

  def create
    ::Forum::Category::Watch.(@category, current_user)
    render json: { is_watching: true }
  end

  def destroy
    ::Forum::Category::Unwatch.(@category, current_user)
    render json: { is_watching: false }
  end

  private
  # A category the user can't see is reported as missing.
  def use_category!
    @category = ::Forum::Category.find_by(key: params[:category_id])
    render_404(:forum_category_not_found) unless @category&.visible_to?(current_user)
  end
end

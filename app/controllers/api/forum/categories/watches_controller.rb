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
  # A staff-only category is reported as missing to everyone but moderators.
  def use_category!
    @category = ::Forum::Category.includes(:parent).find_by(id: params[:category_id])
    render_404(:forum_category_not_found) unless @category&.visible_to?(current_user)
  end
end

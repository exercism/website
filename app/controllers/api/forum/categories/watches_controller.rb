# Watching a category, and stopping. See Forum::CategoryWatch. With a
# `track_slug` (or "general" for threads about no track), an `exercise_slug` or
# a `locale`, it is only for that part of the category, as in the list's URL.
class API::Forum::Categories::WatchesController < API::Forum::BaseController
  before_action :use_list!

  def create
    ::Forum::Category::Watch.(@list.category, current_user, filter:)
    render json: { is_watching: true }
  end

  def destroy
    ::Forum::Category::Unwatch.(@list.category, current_user, filter:)
    render json: { is_watching: false }
  end

  private
  # A list the user can't see is reported as missing.
  def use_list!
    category = ::Forum::Category.find_by(key: params[:category_id])
    filters = %i[track_slug exercise_slug locale].filter_map { |key| string_param(key).presence }
    @list = ::Forum::ResolveListPath.([*category.path_slug.split("/"), *filters]) if category
    render_404(:forum_list_not_found) unless @list&.category&.visible_to?(current_user)
  end

  def filter = ::Forum::CategoryWatch.filter_for(track: @list.track, exercise: @list.exercise, locale: @list.locale)
end

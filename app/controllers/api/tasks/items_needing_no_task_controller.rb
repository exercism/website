# Marks an item as needing no task. It leaves any task it was linked to, and is
# handled as HandledItemsController handles it.
class API::Tasks::ItemsNeedingNoTaskController < API::Tasks::BaseController
  before_action :use_item!

  def update
    last_activity_at = time_param(:last_activity_at)
    return render_400(:task_invalid_last_activity_at) unless last_activity_at

    cleared = ::Task::MarkItemAsNeedingNoTask.(@item, last_activity_at)

    render json: { cleared:, item: ::Task::SerializeItem.(@item) }
  end
end

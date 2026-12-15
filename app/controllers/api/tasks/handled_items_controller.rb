# Marks an item handled, with the last_activity_at that exercism-agent read.
# If something newer has arrived since, the item stays pending, and
# `cleared` is false.
class API::Tasks::HandledItemsController < API::Tasks::BaseController
  before_action :use_item!

  def update
    last_activity_at = time_param(:last_activity_at)
    return render_400(:task_invalid_last_activity_at) unless last_activity_at

    cleared = ::Task::MarkItemHandled.(@item, last_activity_at)

    render json: { cleared:, item: ::Task::SerializeItem.(@item) }
  end
end

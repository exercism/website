class API::Tasks::ItemsController < API::Tasks::BaseController
  before_action :use_task!
  before_action -> { use_item!(string_param(:type), params[:id]) }

  def create
    ::Task::LinkItem.(@task, @item)

    render json: { task: ::Task::Serialize.(@task.reload) }
  end

  def destroy
    ::Task::UnlinkItem.(@task, @item)

    render json: { task: ::Task::Serialize.(@task.reload) }
  end
end

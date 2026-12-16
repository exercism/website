# Anyone signed in can watch or unwatch a task they can see.
class API::Tasks::WatchesController < API::BaseController
  before_action :use_task!

  def create
    ::Task::Watch.(@task, current_user)

    render json: { is_watching: true }
  end

  def destroy
    ::Task::Unwatch.(@task, current_user)

    render json: { is_watching: false }
  end

  private
  def use_task!
    @task = ::Task.where(id: ::TaskItem.visible_to(current_user).select(:task_id)).find_by(uuid: params[:task_uuid])
    render_404(:task_not_found) unless @task
  end
end

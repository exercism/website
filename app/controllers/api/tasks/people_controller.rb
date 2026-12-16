# waiting_on replaces the people the task is waiting on, and contributors adds
# to its contributors. Each person is { handle: } or { github_username: }.
class API::Tasks::PeopleController < API::Tasks::BaseController
  before_action :use_task!

  def update
    ::Task::UpdatePeople.(@task, waiting_on: people(:waiting_on), contributors: people(:contributors))

    render json: { task: ::Task::Serialize.(@task.reload) }
  end

  private
  def people(key)
    return nil unless params.key?(key)

    refs = Array(params[key]).filter_map do |ref|
      ref.permit(:handle, :github_username).to_h.symbolize_keys if ref.respond_to?(:permit)
    end
    ::Task::FindPeople.(refs)
  end
end

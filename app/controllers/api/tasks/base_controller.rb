# exercism-agent's API for tasks (see docs/context/tasks.md). Only the agent
# (the system user) can use it.
class API::Tasks::BaseController < API::BaseController
  include ScalarParams

  prepend_before_action :disable_caching!
  before_action :ensure_agent!

  rescue_from ActiveRecord::RecordInvalid do |e|
    render_400(:failed_validations, errors: e.record.errors.as_json)
  end
  rescue_from ::Task::UnknownPeopleError do |e|
    render_400(:task_unknown_people, names: e.names)
  end

  private
  def ensure_agent!
    render_403(:task_agent_only) unless current_user.system?
  end

  def disable_caching!
    response.headers["Cache-Control"] = "private, no-store"
  end

  def use_task!
    @task = ::Task.find_by(uuid: params[:task_uuid] || params[:uuid])
    render_404(:task_not_found) unless @task
  end

  def use_item!(type = params[:type], id = params[:id])
    @item = ::TaskItem.find_record(type, id)
    render_404(:task_item_not_found) unless @item
  end

  # A time sent back as it was read, such as "2026-12-15T10:00:00.123456Z".
  def time_param(key)
    value = string_param(key)
    value.present? ? Time.iso8601(value) : nil
  rescue ArgumentError
    nil
  end
end

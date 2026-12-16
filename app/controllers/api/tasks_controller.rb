class API::TasksController < API::Tasks::BaseController
  before_action :use_task!, only: :update

  def create
    items = find_items
    return render_404(:task_item_not_found) if items.include?(nil)

    task = ::Task::Create.(string_param(:title), items:)

    render json: { task: ::Task::Serialize.(task) }, status: :created
  end

  def update
    ::Task::Update.(@task, string_param(:title))

    render json: { task: ::Task::Serialize.(@task) }
  end

  private
  # Each item is { type:, id: }, as the pending items list gives them.
  def find_items
    Array(params[:items]).map do |ref|
      next unless ref.respond_to?(:permit)

      ref = ref.permit(:type, :id)
      ::TaskItem.find_record(ref[:type], ref[:id])
    end
  end
end

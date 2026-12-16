class Task::UnlinkItem
  include Mandate

  initialize_with :task, :item

  def call = TaskItem.where(task:, item:).delete_all
end

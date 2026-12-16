class Task::MarkItemAsNeedingNoTask
  include Mandate

  initialize_with :item, :last_activity_at

  def call
    TaskItem.where(item:).delete_all
    Task::MarkItemHandled.(item, last_activity_at)
  end
end

# An item belongs to one task at most, so linking it moves it from any other task.
class Task::LinkItem
  include Mandate

  initialize_with :task, :item

  def call
    link = TaskItem.find_or_initialize_by(item:)
    link.update!(task:)
  rescue ActiveRecord::RecordNotUnique
    retry
  end
end

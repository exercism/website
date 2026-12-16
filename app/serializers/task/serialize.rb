# A task, as exercism-agent reads it.
class Task::Serialize
  include Mandate

  initialize_with :task

  def call
    {
      uuid: task.uuid,
      title: task.title,
      waiting_on: task.waiting_on.map(&:handle).sort,
      contributors: task.contributors.map(&:handle).sort,
      items: task.items.map { |item| Task::SerializeItem.(item, with_task: false) }
    }
  end
end

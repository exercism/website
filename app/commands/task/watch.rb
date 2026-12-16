class Task::Watch
  include Mandate

  initialize_with :task, :user

  def call
    TaskWatch.upsert({ task_id: task.id, user_id: user.id, watching: true }, unique_by: %i[user_id task_id])
  end
end

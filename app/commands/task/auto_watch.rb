# Starts the users watching the task, apart from anyone who chose to unwatch it.
class Task::AutoWatch
  include Mandate

  initialize_with :task, :users

  def call
    return if users.empty?

    TaskWatch.insert_all(
      users.map { |user| { task_id: task.id, user_id: user.id, watching: true } },
      unique_by: %i[user_id task_id]
    )
  end
end

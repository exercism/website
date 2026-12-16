# The people the task is waiting on replace the old list, and new contributors
# are added to the old ones. Everyone added starts watching the task, unless
# they chose to unwatch it.
class Task::UpdatePeople
  include Mandate

  initialize_with :task, waiting_on: nil, contributors: nil

  def call
    ActiveRecord::Base.transaction do
      replace_waiting_on!
      add_contributors!
    end
    Task::AutoWatch.(task, [*waiting_on, *contributors].uniq)
  end

  private
  def replace_waiting_on!
    return if waiting_on.nil?

    task.people.waiting_on.where.not(user: waiting_on).delete_all
    add_people!(waiting_on, :waiting_on)
  end

  def add_contributors!
    return if contributors.nil?

    add_people!(contributors, :contributor)
  end

  def add_people!(users, role)
    return if users.empty?

    TaskPerson.insert_all(
      users.map { |user| { task_id: task.id, user_id: user.id, role: TaskPerson.roles[role] } },
      unique_by: %i[task_id role user_id]
    )
  end
end

class Task::Update
  include Mandate

  initialize_with :task, :title

  def call = task.update!(title:)
end

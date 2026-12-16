require "test_helper"

class Task::CreateTest < ActiveSupport::TestCase
  test "creates a task with its items" do
    issue = create :github_issue, :random
    thread = create :forum_thread

    task = Task::Create.("Add Yacht", items: [issue, thread])

    assert_equal "Add Yacht", task.title
    assert_equal_arrays [issue, thread], task.items
  end

  test "refuses a task without a title" do
    assert_raises(ActiveRecord::RecordInvalid) { Task::Create.("") }
    refute Task.exists?
  end
end

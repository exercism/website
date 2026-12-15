require "test_helper"

class Task::LinkItemTest < ActiveSupport::TestCase
  test "links an item" do
    task = create :task
    issue = create :github_issue, :random

    Task::LinkItem.(task, issue)

    assert_equal [issue], task.items
  end

  test "moves an item from another task" do
    old_task = create :task
    task = create :task
    issue = create :github_issue, :random
    Task::LinkItem.(old_task, issue)

    Task::LinkItem.(task, issue)

    assert_empty old_task.reload.items
    assert_equal [issue], task.reload.items
  end

  test "linking twice keeps one link" do
    task = create :task
    issue = create :github_issue, :random

    Task::LinkItem.(task, issue)
    Task::LinkItem.(task, issue)

    assert_equal 1, TaskItem.count
  end
end

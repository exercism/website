require "test_helper"

class Task::UnlinkItemTest < ActiveSupport::TestCase
  test "unlinks an item" do
    task = create :task
    issue = create :github_issue, :random
    thread = create :forum_thread
    Task::LinkItem.(task, issue)
    Task::LinkItem.(task, thread)

    Task::UnlinkItem.(task, issue)

    assert_equal [thread], task.reload.items
  end

  test "leaves an item linked to another task" do
    task = create :task
    issue = create :github_issue, :random
    Task::LinkItem.(task, issue)

    Task::UnlinkItem.(create(:task), issue)

    assert_equal [issue], task.reload.items
  end
end

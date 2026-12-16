require "test_helper"

class TaskTest < ActiveSupport::TestCase
  test "gets a uuid" do
    assert create(:task).uuid.present?
  end

  test "items skips links whose record has gone" do
    task = create :task
    issue = create :github_issue, :random
    thread = create :forum_thread
    Task::LinkItem.(task, issue)
    Task::LinkItem.(task, thread)
    issue.destroy

    assert_equal [thread], task.reload.items
  end

  test "an issue, pull request or thread knows its task" do
    task = create :task
    pull_request = create :github_pull_request, :random
    Task::LinkItem.(task, pull_request)

    assert_equal task, pull_request.reload.task
  end
end

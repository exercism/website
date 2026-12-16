require "test_helper"

class Task::MarkItemAsNeedingNoTaskTest < ActiveSupport::TestCase
  test "unlinks the item and clears it" do
    task = create :task
    pull_request = create :github_pull_request
    Task::LinkItem.(task, pull_request)
    pull_request.record_activity!

    assert Task::MarkItemAsNeedingNoTask.(pull_request, pull_request.last_activity_at)

    refute pull_request.reload.agent_pending?
    assert_empty task.reload.items
  end
end

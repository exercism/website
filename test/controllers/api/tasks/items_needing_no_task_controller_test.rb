require_relative "../base_test_case"

class API::Tasks::ItemsNeedingNoTaskControllerTest < API::BaseTestCase
  test "marks an item as needing no task" do
    setup_agent
    task = create :task
    pull_request = create :github_pull_request, :random
    Task::LinkItem.(task, pull_request)
    pull_request.record_activity!

    patch api_tasks_item_needing_no_task_path("github_pull_request", pull_request.id), params: {
      last_activity_at: pull_request.last_activity_at.iso8601(6)
    }, headers: @headers, as: :json

    assert_response :ok
    refute pull_request.reload.agent_pending?
    assert_empty task.reload.items
  end

  private
  def setup_agent = setup_user(create(:user, :system))
end

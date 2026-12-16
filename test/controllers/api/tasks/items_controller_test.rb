require_relative "../base_test_case"

class API::Tasks::ItemsControllerTest < API::BaseTestCase
  test "links and unlinks items" do
    setup_agent
    task = create :task
    pull_request = create :github_pull_request, :random

    post api_task_items_path(task), params: { type: "github_pull_request", id: pull_request.id }, headers: @headers,
      as: :json
    assert_response :ok
    assert_equal [pull_request], task.reload.items

    delete api_task_item_path(task, "github_pull_request", pull_request.id), headers: @headers, as: :json
    assert_response :ok
    assert_empty task.reload.items
  end

  private
  def setup_agent = setup_user(create(:user, :system))
end

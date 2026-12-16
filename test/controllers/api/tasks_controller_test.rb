require_relative "./base_test_case"

class API::TasksControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_tasks_path, method: :post

  test "creates a task with items" do
    setup_agent
    issue = create :github_issue, :random
    thread = create :forum_thread

    post api_tasks_path, params: {
      title: "Add Yacht", items: [{ type: "github_issue", id: issue.id }, { type: "forum_thread", id: thread.id }]
    }, headers: @headers, as: :json

    assert_response :created
    task = Task.last
    assert_equal "Add Yacht", task.title
    assert_equal_arrays [issue, thread], task.items
    assert_equal task.uuid, response.parsed_body.dig("task", "uuid")
  end

  test "refuses a task with an unknown item" do
    setup_agent

    post api_tasks_path, params: { title: "Add Yacht", items: [{ type: "github_issue", id: 0 }] },
      headers: @headers, as: :json

    assert_response :not_found
    refute Task.exists?
  end

  test "refuses a task without a title" do
    setup_agent

    post api_tasks_path, params: { title: "" }, headers: @headers, as: :json

    assert_response :bad_request
  end

  test "updates a task's title" do
    setup_agent
    task = create :task

    patch api_task_path(task), params: { title: "A new title" }, headers: @headers, as: :json

    assert_response :ok
    assert_equal "A new title", task.reload.title
  end

  private
  def setup_agent = setup_user(create(:user, :system))
end

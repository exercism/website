require_relative "../base_test_case"

class API::Tasks::PendingItemsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_tasks_pending_items_path

  test "only exercism-agent can use the API" do
    setup_user(create(:user, :admin))
    task = create :task
    issue = create :github_issue, :random

    get api_tasks_pending_items_path, headers: @headers, as: :json
    assert_response :forbidden

    post api_tasks_path, params: { title: "A task" }, headers: @headers, as: :json
    assert_response :forbidden

    patch api_task_people_path(task), params: { waiting_on: [] }, headers: @headers, as: :json
    assert_response :forbidden

    patch api_tasks_handled_item_path("github_issue", issue.id), params: { last_activity_at: Time.current.iso8601(6) },
      headers: @headers, as: :json
    assert_response :forbidden

    assert_equal "task_agent_only", response.parsed_body.dig("error", "type")
  end

  test "lists the pending items with their tasks" do
    setup_agent
    task = create :task, title: "Add Yacht"
    issue = create :github_issue, :random, repo: "exercism/ruby", private_repo: true
    thread = create :forum_thread
    Task::LinkItem.(task, issue)
    Task::UpdatePeople.(task, waiting_on: [create(:user, handle: "alice")])
    issue.record_activity!(Time.utc(2026, 12, 1, 10))
    thread.record_activity!(Time.utc(2026, 12, 2, 10))
    create :github_pull_request, :random

    get api_tasks_pending_items_path, headers: @headers, as: :json

    assert_response :ok
    items = response.parsed_body["items"]
    assert_equal([issue.id, thread.id], items.map { |item| item["id"] })

    issue.reload
    assert_equal({
      "type" => "github_issue",
      "id" => issue.id,
      "title" => issue.title,
      "url" => issue.github_url,
      "repo" => "exercism/ruby",
      "number" => issue.number,
      "state" => "open",
      "is_private" => true,
      "last_activity_at" => issue.last_activity_at.iso8601(6),
      "agent_pending_since" => "2026-12-01T10:00:00.000000Z",
      "task" => {
        "uuid" => task.uuid,
        "title" => "Add Yacht",
        "waiting_on" => ["alice"],
        "contributors" => [],
        "items" => [{
          "type" => "github_issue", "id" => issue.id, "title" => issue.title, "url" => issue.github_url,
          "repo" => "exercism/ruby", "number" => issue.number, "state" => "open", "is_private" => true,
          "last_activity_at" => issue.last_activity_at.iso8601(6), "agent_pending_since" => "2026-12-01T10:00:00.000000Z"
        }]
      }
    }, items.first)
    assert_equal "forum_thread", items.second["type"]
    assert_nil items.second["task"]
    assert_equal({ "current_page" => 1, "total_count" => 2, "total_pages" => 1 }, response.parsed_body["meta"])
  end

  private
  def setup_agent = setup_user(create(:user, :system))
end

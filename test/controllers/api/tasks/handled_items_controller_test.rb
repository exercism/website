require_relative "../base_test_case"

class API::Tasks::HandledItemsControllerTest < API::BaseTestCase
  test "marks an item handled" do
    setup_agent
    issue = create :github_issue, :random
    issue.record_activity!

    patch api_tasks_handled_item_path("github_issue", issue.id), params: {
      last_activity_at: issue.last_activity_at.iso8601(6)
    }, headers: @headers, as: :json

    assert_response :ok
    assert response.parsed_body["cleared"]
    refute issue.reload.agent_pending?
  end

  test "leaves an item pending when something newer arrived" do
    setup_agent
    thread = create :forum_thread
    thread.record_activity!
    read_at = thread.last_activity_at.iso8601(6)
    travel 1.second
    thread.record_activity!

    patch api_tasks_handled_item_path("forum_thread", thread.id), params: { last_activity_at: read_at },
      headers: @headers, as: :json

    assert_response :ok
    refute response.parsed_body["cleared"]
    assert thread.reload.agent_pending?
  end

  test "refuses to mark an item handled without a time" do
    setup_agent
    issue = create :github_issue, :random

    patch api_tasks_handled_item_path("github_issue", issue.id), params: { last_activity_at: "yesterday" },
      headers: @headers, as: :json

    assert_response :bad_request
  end

  private
  def setup_agent = setup_user(create(:user, :system))
end

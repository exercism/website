require_relative "../base_test_case"

class API::Tasks::PeopleControllerTest < API::BaseTestCase
  test "updates the people" do
    setup_agent
    task = create :task
    alice = create :user, handle: "alice"
    bob = create :user
    bob.data.update!(github_username: "bob-gh")

    patch api_task_people_path(task), params: {
      waiting_on: [{ handle: "alice" }], contributors: [{ github_username: "bob-gh" }]
    }, headers: @headers, as: :json

    assert_response :ok
    assert_equal [alice], task.reload.waiting_on
    assert_equal [bob], task.contributors
    assert_equal ["alice"], response.parsed_body.dig("task", "waiting_on")
  end

  test "names unknown people and changes nothing" do
    setup_agent
    task = create :task

    patch api_task_people_path(task), params: { waiting_on: [{ handle: "nobody" }] }, headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "task_unknown_people", response.parsed_body.dig("error", "type")
    assert_equal ["nobody"], response.parsed_body.dig("error", "names")
  end

  private
  def setup_agent = setup_user(create(:user, :system))
end

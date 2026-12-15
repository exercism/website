require_relative "../base_test_case"

class API::Tasks::WatchesControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_task_watch_path, args: 1, method: :post

  test "watches and unwatches a task" do
    setup_user
    task = create :task
    Task::LinkItem.(task, create(:github_issue, :random))

    post api_task_watch_path(task), headers: @headers, as: :json
    assert_response :ok
    assert response.parsed_body["is_watching"]
    assert TaskWatch.find_by(task:, user: @current_user).watching

    delete api_task_watch_path(task), headers: @headers, as: :json
    assert_response :ok
    refute response.parsed_body["is_watching"]
    refute TaskWatch.find_by(task:, user: @current_user).watching
  end

  test "a task the user can't see is missing" do
    setup_user
    task = create :task
    Task::LinkItem.(task, create(:github_issue, :random, private_repo: true))

    post api_task_watch_path(task), headers: @headers, as: :json

    assert_response :not_found
  end
end

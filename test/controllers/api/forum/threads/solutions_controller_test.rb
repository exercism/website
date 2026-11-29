require_relative "../../base_test_case"

class API::Forum::Threads::SolutionsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_thread_solution_path, args: 1, method: :patch

  setup do
    @author = create :user
    @thread = create :forum_thread, user: @author
    create :forum_post, thread: @thread
    @reply = create :forum_post, thread: @thread
  end

  test "the author can mark and unmark a solution" do
    setup_user(@author)

    patch api_forum_thread_solution_path(@thread), params: { post_id: @reply.id }, headers: @headers, as: :json
    assert_response :ok
    assert_equal({ "id" => @reply.id, "number" => 2 }, response.parsed_body["thread"]["solution_post"])

    delete api_forum_thread_solution_path(@thread), headers: @headers, as: :json
    assert_response :ok
    assert_nil response.parsed_body["thread"]["solution_post"]
  end

  test "staff can mark a solution" do
    setup_user(create(:user, roles: [:maintainer_admin]))

    patch api_forum_thread_solution_path(@thread), params: { post_id: @reply.id }, headers: @headers, as: :json

    assert_response :ok
  end

  test "other users cannot" do
    setup_user

    patch api_forum_thread_solution_path(@thread), params: { post_id: @reply.id }, headers: @headers, as: :json

    assert_response :forbidden
    refute @thread.reload.solved?
  end
end

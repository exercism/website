require_relative "../../base_test_case"

class API::Forum::Threads::SolutionsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_thread_solution_path, args: 1, method: :patch
  guard_incorrect_token! :api_forum_thread_solution_path, args: 1, method: :delete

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
    assert_equal @reply, @thread.reload.solution_post
    assert response.parsed_body.dig("thread", "is_solved")
    assert_equal({ "id" => @reply.id, "number" => 2 }, response.parsed_body.dig("thread", "solution_post"))
    assert_equal([[@reply.id, true]], response.parsed_body["posts"].map { |p| [p["id"], p["is_solution"]] })

    delete api_forum_thread_solution_path(@thread), headers: @headers, as: :json

    assert_response :ok
    refute @thread.reload.solved?
    refute response.parsed_body.dig("thread", "is_solved")
    assert_equal([[@reply.id, false]], response.parsed_body["posts"].map { |p| [p["id"], p["is_solution"]] })
  end

  test "marking another post returns both posts that changed" do
    setup_user(@author)
    other = create :forum_post, thread: @thread
    @thread.update!(solution_post: @reply)

    patch api_forum_thread_solution_path(@thread), params: { post_id: other.id }, headers: @headers, as: :json

    assert_response :ok
    assert_equal([[@reply.id, false], [other.id, true]], response.parsed_body["posts"].map { |p| [p["id"], p["is_solution"]] })
  end

  test "staff can mark a solution" do
    setup_user create(:user, roles: [:maintainer_admin])

    patch api_forum_thread_solution_path(@thread), params: { post_id: @reply.id }, headers: @headers, as: :json

    assert_response :ok
    assert @thread.reload.solved?
  end

  test "other users can't" do
    setup_user

    patch api_forum_thread_solution_path(@thread), params: { post_id: @reply.id }, headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_solution_not_markable", response.parsed_body.dig("error", "type")
    refute @thread.reload.solved?
  end

  test "the opening post can't be the solution" do
    setup_user(@author)

    patch api_forum_thread_solution_path(@thread), params: { post_id: @thread.first_post.id }, headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "forum_post_not_in_thread", response.parsed_body.dig("error", "type")
    refute @thread.reload.solved?
  end

  test "a post from another thread can't be the solution" do
    setup_user(@author)

    patch api_forum_thread_solution_path(@thread), params: { post_id: create(:forum_post).id }, headers: @headers, as: :json

    assert_response :bad_request
    refute @thread.reload.solved?
  end

  test "a deleted post can't be marked as the solution" do
    setup_user(@author)
    @reply.update!(deleted_at: Time.current)

    patch api_forum_thread_solution_path(@thread), params: { post_id: @reply.id }, headers: @headers, as: :json

    assert_response :bad_request
    refute @thread.reload.solved?
  end

  test "a deleted thread can't be marked, even by staff" do
    setup_user create(:user, roles: [:maintainer_admin])
    @thread.update!(deleted_at: Time.current)

    patch api_forum_thread_solution_path(@thread), params: { post_id: @reply.id }, headers: @headers, as: :json

    assert_response :forbidden
    refute @thread.reload.solved?
  end

  test "a staff-only thread is a 404 to everyone else" do
    setup_user(@author)
    @thread.category.update!(staff_only: true)

    patch api_forum_thread_solution_path(@thread), params: { post_id: @reply.id }, headers: @headers, as: :json

    assert_response :not_found
  end

  test "is limited to 10 a minute" do
    setup_user(@author)
    Rails.cache.write("rate-limit:forum_solutions:#{@author.id}", 10)

    patch api_forum_thread_solution_path(@thread), params: { post_id: @reply.id }, headers: @headers, as: :json

    assert_response :too_many_requests
    refute @thread.reload.solved?
  end
end

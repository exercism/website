require_relative "../../base_test_case"

class API::Forum::Threads::MovesControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_thread_move_path, args: 1, method: :post

  setup do
    @thread = create :forum_thread
    create :forum_post, thread: @thread, user: @thread.user
    @reply = create :forum_post, thread: @thread
  end

  test "moderators move posts to a new thread" do
    setup_user create(:user, roles: [:moderator])

    post api_forum_thread_move_path(@thread), params: {
      post_ids: [@reply.id], to: { title: "A thread of its own", category_id: "programming" }
    }, headers: @headers, as: :json

    assert_response :ok
    moved = @reply.reload.thread
    refute_equal @thread, moved
    assert_equal ["A thread of its own", @reply.user, 1], [moved.title, moved.user, @reply.number]
    assert_equal 1, response.parsed_body["post_number"]
    assert_equal moved.id, response.parsed_body.dig("thread", "id")
  end

  test "moderators move posts to the end of an existing thread" do
    setup_user create(:user, roles: [:moderator])
    destination = create :forum_thread
    create :forum_post, thread: destination

    post api_forum_thread_move_path(@thread), params: { post_ids: [@reply.id], to: { thread_id: destination.id } },
      headers: @headers, as: :json

    assert_response :ok
    assert_equal [destination, 2], [@reply.reload.thread, @reply.number]
    assert_equal 2, response.parsed_body["post_number"]
  end

  test "the opening post can't move" do
    setup_user create(:user, roles: [:moderator])
    destination = create :forum_thread

    post api_forum_thread_move_path(@thread), params: { post_ids: [@thread.first_post.id], to: { thread_id: destination.id } },
      headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "forum_opening_post_not_movable", response.parsed_body.dig("error", "type")
  end

  test "a missing destination thread is a 404" do
    setup_user create(:user, roles: [:moderator])

    post api_forum_thread_move_path(@thread), params: { post_ids: [@reply.id], to: { thread_id: 0 } },
      headers: @headers, as: :json

    assert_response :not_found
    assert_equal "forum_thread_not_found", response.parsed_body.dig("error", "type")
  end

  test "a new thread needs a category" do
    setup_user create(:user, roles: [:moderator])

    post api_forum_thread_move_path(@thread), params: { post_ids: [@reply.id], to: { title: "A thread of its own" } },
      headers: @headers, as: :json

    assert_response :not_found
    assert_equal "forum_category_not_found", response.parsed_body.dig("error", "type")
    assert_equal @thread, @reply.reload.thread
  end

  test "a new thread needs a title" do
    setup_user create(:user, roles: [:moderator])

    post api_forum_thread_move_path(@thread), params: { post_ids: [@reply.id], to: { title: "", category_id: "programming" } },
      headers: @headers, as: :json

    assert_response :bad_request
    assert_equal @thread, @reply.reload.thread
  end

  test "other users can't move posts" do
    setup_user create(:user)
    destination = create :forum_thread

    post api_forum_thread_move_path(@thread), params: { post_ids: [@reply.id], to: { thread_id: destination.id } },
      headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_moderator_required", response.parsed_body.dig("error", "type")
    assert_equal @thread, @reply.reload.thread
  end
end

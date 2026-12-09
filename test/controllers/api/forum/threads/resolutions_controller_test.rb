require_relative "../../base_test_case"

class API::Forum::Threads::ResolutionsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_thread_resolution_path, args: 1, method: :patch
  guard_incorrect_token! :api_forum_thread_resolution_path, args: 1, method: :delete

  setup do
    @author = create :user
    @thread = create :forum_thread, user: @author
    create :forum_post, thread: @thread
    @reply = create :forum_post, thread: @thread
  end

  test "the author can mark and unmark a resolution" do
    setup_user(@author)

    patch api_forum_thread_resolution_path(@thread), params: { post_id: @reply.id }, headers: @headers, as: :json

    assert_response :ok
    assert_equal @reply, @thread.reload.resolution_post
    assert response.parsed_body.dig("thread", "is_resolved")
    resolution_post = response.parsed_body.dig("thread", "resolution_post")
    assert_equal [@reply.id, 2, @reply.user.handle, "Here is my question.", @author.handle],
      [resolution_post["id"], resolution_post["number"], resolution_post.dig("author", "handle"),
       resolution_post["excerpt"], resolution_post.dig("marked_by", "handle")]
    assert_equal([[@reply.id, true]], response.parsed_body["posts"].map { |p| [p["id"], p["is_resolution"]] })

    delete api_forum_thread_resolution_path(@thread), headers: @headers, as: :json

    assert_response :ok
    refute @thread.reload.resolved?
    refute response.parsed_body.dig("thread", "is_resolved")
    assert_equal([[@reply.id, false]], response.parsed_body["posts"].map { |p| [p["id"], p["is_resolution"]] })
  end

  test "marking another post returns both posts that changed" do
    setup_user(@author)
    other = create :forum_post, thread: @thread
    @thread.update!(resolution_post: @reply)

    patch api_forum_thread_resolution_path(@thread), params: { post_id: other.id }, headers: @headers, as: :json

    assert_response :ok
    assert_equal([[@reply.id, false], [other.id, true]], response.parsed_body["posts"].map { |p| [p["id"], p["is_resolution"]] })
  end

  test "staff can mark a resolution" do
    setup_user create(:user, roles: [:moderator])

    patch api_forum_thread_resolution_path(@thread), params: { post_id: @reply.id }, headers: @headers, as: :json

    assert_response :ok
    assert @thread.reload.resolved?
  end

  test "other users can't" do
    setup_user

    patch api_forum_thread_resolution_path(@thread), params: { post_id: @reply.id }, headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_resolution_not_markable", response.parsed_body.dig("error", "type")
    refute @thread.reload.resolved?
  end

  test "the opening post can't be the resolution" do
    setup_user(@author)

    patch api_forum_thread_resolution_path(@thread), params: { post_id: @thread.first_post.id }, headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "forum_post_not_in_thread", response.parsed_body.dig("error", "type")
    refute @thread.reload.resolved?
  end

  test "a post from another thread can't be the resolution" do
    setup_user(@author)

    patch api_forum_thread_resolution_path(@thread), params: { post_id: create(:forum_post).id }, headers: @headers, as: :json

    assert_response :bad_request
    refute @thread.reload.resolved?
  end

  test "a deleted post can't be marked as the resolution" do
    setup_user(@author)
    @reply.update!(deleted_at: Time.current)

    patch api_forum_thread_resolution_path(@thread), params: { post_id: @reply.id }, headers: @headers, as: :json

    assert_response :bad_request
    refute @thread.reload.resolved?
  end

  test "a deleted thread can't be marked, even by staff" do
    setup_user create(:user, roles: [:moderator])
    @thread.update!(deleted_at: Time.current)

    patch api_forum_thread_resolution_path(@thread), params: { post_id: @reply.id }, headers: @headers, as: :json

    assert_response :forbidden
    refute @thread.reload.resolved?
  end

  test "a thread in the Moderators category is a 404 to everyone else" do
    setup_user(@author)
    @thread.update!(category: Forum::Category.find(:building_moderators))

    patch api_forum_thread_resolution_path(@thread), params: { post_id: @reply.id }, headers: @headers, as: :json

    assert_response :not_found
  end

  test "is limited to 10 a minute" do
    setup_user(@author)
    Rails.cache.write("rate-limit:forum_resolutions:#{@author.id}", 10)

    patch api_forum_thread_resolution_path(@thread), params: { post_id: @reply.id }, headers: @headers, as: :json

    assert_response :too_many_requests
    refute @thread.reload.resolved?
  end
end

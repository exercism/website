require_relative "../../base_test_case"

class API::Forum::Posts::LikesControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_post_like_path, args: 1, method: :post
  guard_incorrect_token! :api_forum_post_like_path, args: 1, method: :delete

  test "likes and unlikes a post" do
    setup_user
    post_record = create :forum_post

    post api_forum_post_like_path(post_record), headers: @headers, as: :json
    assert_response :ok
    assert_equal({ "post_id" => post_record.id, "likes_count" => 1, "is_liked" => true }, response.parsed_body)

    delete api_forum_post_like_path(post_record), headers: @headers, as: :json
    assert_equal({ "post_id" => post_record.id, "likes_count" => 0, "is_liked" => false }, response.parsed_body)
  end

  test "you cannot like a post that is pending moderation" do
    setup_user
    post_record = create :forum_post, moderation_status: :flagged

    post api_forum_post_like_path(post_record), headers: @headers, as: :json

    assert_response :not_found
  end

  test "a moderator cannot like a post that is pending moderation" do
    setup_user(create(:user, roles: [:moderator]))
    post_record = create :forum_post, moderation_status: :flagged

    post api_forum_post_like_path(post_record), headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "forum_post_pending_moderation", response.parsed_body.dig("error", "type")
  end

  test "you cannot like your own post" do
    setup_user
    post_record = create :forum_post, user: @current_user

    post api_forum_post_like_path(post_record), headers: @headers, as: :json

    assert_response :forbidden
  end

  test "a user who hasn't onboarded can like a post" do
    setup_user(create(:user, :not_onboarded))
    post_record = create :forum_post

    post api_forum_post_like_path(post_record), headers: @headers, as: :json

    assert_response :ok
  end

  test "a deleted post is a 404" do
    setup_user
    post_record = create :forum_post, deleted_at: Time.current

    post api_forum_post_like_path(post_record), headers: @headers, as: :json

    assert_response :not_found
    assert_equal 0, post_record.reload.likes_count
  end

  test "a post in a deleted thread can't be liked, even by staff" do
    thread = create :forum_thread, deleted_at: Time.current
    setup_user(create(:user, roles: [:moderator]))
    post_record = create(:forum_post, thread:)

    post api_forum_post_like_path(post_record), headers: @headers, as: :json

    assert_response :not_found
  end
end

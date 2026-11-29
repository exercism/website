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
end

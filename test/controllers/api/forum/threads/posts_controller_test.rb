require_relative "../../base_test_case"

class API::Forum::Threads::PostsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_thread_posts_path, args: 1, method: :post

  test "creates a reply" do
    setup_user
    thread = create :forum_thread
    first = create :forum_post, thread: thread

    post api_forum_thread_posts_path(thread), params: { content_markdown: "A reply", reply_to_post_id: first.id },
      headers: @headers, as: :json

    assert_response :created
    assert_equal 2, response.parsed_body["post"]["number"]
    assert_equal 1, response.parsed_body["post"]["reply_to_post_number"]
  end

  test "rejects replies to closed threads" do
    setup_user
    thread = create :forum_thread, closed_at: Time.current

    post api_forum_thread_posts_path(thread), params: { content_markdown: "A reply" }, headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_thread_closed", response.parsed_body["error"]["type"]
  end

  test "a user who hasn't onboarded is told to onboard before posting" do
    setup_user(create(:user, :not_onboarded))
    thread = create :forum_thread

    post api_forum_thread_posts_path(thread), params: { content_markdown: "Hello there" }, headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "not_onboarded", response.parsed_body.dig("error", "type")
  end

  test "is limited to 20 posts in 10 minutes" do
    setup_user
    thread = create :forum_thread
    Rails.cache.write("rate-limit:forum_posts:#{@current_user.id}", 20)

    post api_forum_thread_posts_path(thread), params: { content_markdown: "A reply" }, headers: @headers, as: :json

    assert_response :too_many_requests
  end
end

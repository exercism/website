require_relative "../base_test_case"

class API::Forum::PostsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_post_path, args: 1, method: :patch

  test "the author can edit a post" do
    setup_user
    post_record = create :forum_post, user: @current_user, content_markdown: "Old"

    patch api_forum_post_path(post_record), params: { content_markdown: "New" }, headers: @headers, as: :json

    assert_response :ok
    assert_equal "<p>New</p>\n", response.parsed_body["post"]["content_html"]
    assert_equal 1, response.parsed_body["post"]["revisions_count"]
  end

  test "other users cannot edit a post" do
    setup_user
    post_record = create :forum_post, content_markdown: "Old"

    patch api_forum_post_path(post_record), params: { content_markdown: "New" }, headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "Old", post_record.reload.content_markdown
  end

  test "an author can't edit a post in a closed thread" do
    setup_user
    post_record = create :forum_post, user: @current_user, thread: create(:forum_thread, closed_at: Time.current)

    patch api_forum_post_path(post_record), params: { content_markdown: "Changed" }, headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_post_not_editable", response.parsed_body.dig("error", "type")
  end
end

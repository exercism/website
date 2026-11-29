require_relative "../base_test_case"

class API::Forum::MarkdownControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_markdown_preview_path, method: :post

  test "renders markdown the way a post is saved" do
    setup_user

    post api_forum_markdown_preview_path, params: { content_markdown: "# Title\n\n[x](https://example.com)" },
      headers: @headers, as: :json

    assert_response :ok
    assert_equal Forum::Post.render_markdown("# Title\n\n[x](https://example.com)"), response.parsed_body["html"]
    assert_includes response.parsed_body["html"], "nofollow"
  end
end

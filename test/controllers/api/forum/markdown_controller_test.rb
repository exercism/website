require_relative "../base_test_case"

class API::Forum::MarkdownControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_markdown_preview_path, method: :post

  test "renders markdown the way a post is saved" do
    setup_user

    post api_forum_markdown_preview_path, params: { content_markdown: "# Title\n\n[x](https://example.com)" },
      headers: @headers, as: :json

    assert_response :ok
    assert_equal Markdown::ParseForForum.("# Title\n\n[x](https://example.com)"), response.parsed_body["html"]
    assert_includes response.parsed_body["html"], "nofollow"
  end

  test "renders mentions like a saved post" do
    setup_user
    create :user, handle: "mentioned"

    post api_forum_markdown_preview_path, params: { content_markdown: "Hi @mentioned" }, headers: @headers, as: :json

    assert_response :ok
    assert_match %r{<strong class="mention" title="[^"]+">@mentioned</strong>}, response.parsed_body["html"]
  end

  test "refuses text longer than a post can be" do
    setup_user

    post api_forum_markdown_preview_path, params: { content_markdown: "x" * (Forum::Post::MAX_LENGTH + 1) },
      headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "forum_preview_too_long", response.parsed_body.dig("error", "type")
  end

  test "has its own allowance, apart from the site-wide limit" do
    setup_user
    Rails.cache.write("rate-limit:#{@current_user.id}", 60)

    post api_forum_markdown_preview_path, params: { content_markdown: "x" }, headers: @headers, as: :json
    assert_response :ok

    Rails.cache.write("rate-limit:forum_preview:#{@current_user.id}", 120)
    post api_forum_markdown_preview_path, params: { content_markdown: "x" }, headers: @headers, as: :json
    assert_response :too_many_requests
  end
end

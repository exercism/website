require_relative "../base_test_case"

class API::Conversations::MarkdownControllerTest < API::BaseTestCase
  guard_incorrect_token! :markdown_preview_api_conversations_path, method: :post

  test "renders markdown the way a message is saved" do
    setup_user
    markdown = "# Title\n\n[x](https://example.com) [math]x^2[/math] <span class=\"btn\">y</span>"

    post markdown_preview_api_conversations_path, params: { content_markdown: markdown }, headers: @headers, as: :json

    assert_response :ok
    assert_equal Markdown::ParseForConversations.(markdown), response.parsed_body["html"]
    assert_equal create(:conversation_message, content_markdown: markdown).content_html, response.parsed_body["html"]
  end

  test "refuses text longer than a message can be" do
    setup_user

    post markdown_preview_api_conversations_path,
      params: { content_markdown: "x" * (Conversation::Message::MAX_LENGTH + 1) }, headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "conversation_preview_too_long", response.parsed_body.dig("error", "type")
  end

  test "has its own allowance, apart from the site-wide limit" do
    setup_user
    Rails.cache.write("rate-limit:#{@current_user.id}", 60)

    post markdown_preview_api_conversations_path, params: { content_markdown: "x" }, headers: @headers, as: :json
    assert_response :ok

    Rails.cache.write("rate-limit:conversation_preview:#{@current_user.id}", 120)
    post markdown_preview_api_conversations_path, params: { content_markdown: "x" }, headers: @headers, as: :json
    assert_response :too_many_requests
  end
end

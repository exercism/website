require_relative './base_test_case'

class API::MarkdownControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_parse_markdown_path, method: :post

  test "#parse parses markdown to HTML" do
    setup_user

    post api_parse_markdown_path,
      params: { markdown: "*Hello*" },
      headers: @headers,
      as: :json

    assert_response :ok
    expected = { html: "<p><em>Hello</em></p>\n" }
    assert_equal expected, JSON.parse(response.body, symbolize_names: true)
  end

  test "#parse previews each mentoring renderer like the saved model" do
    setup_user
    markdown = "# Title\n\nSee https://example.com now"

    {
      "mentor_discussion_post" => create(:mentor_discussion_post, content_markdown: markdown).tap(&:save!).content_html,
      "mentor_request_comment" => create(:mentor_request, comment_markdown: markdown).comment_html,
      "representation_feedback" => create(:exercise_representation, feedback_markdown: markdown).feedback_html
    }.each do |renderer, saved_html|
      post api_parse_markdown_path, params: { markdown:, renderer: }, headers: @headers, as: :json

      assert_response :ok
      assert_includes saved_html, '<a href="https://example.com"'
      assert_equal saved_html, JSON.parse(response.body)["html"], renderer
    end
  end

  test "#parse rejects an unknown renderer" do
    setup_user

    post api_parse_markdown_path, params: { markdown: "x", renderer: "nope" }, headers: @headers, as: :json

    assert_response :bad_request
  end

  test "#parse is rate limited" do
    setup_user

    beginning_of_minute = Time.current.beginning_of_minute
    travel_to beginning_of_minute

    30.times do
      post api_parse_markdown_path, params: { markdown: "*Hello*" }, headers: @headers, as: :json
      assert_response :ok
    end

    post api_parse_markdown_path, params: { markdown: "*Hello*" }, headers: @headers, as: :json
    assert_response :too_many_requests

    # Verify that the rate limit resets every minute
    travel_to beginning_of_minute + 1.minute

    post api_parse_markdown_path, params: { markdown: "*Hello*" }, headers: @headers, as: :json
    assert_response :ok
  end
end

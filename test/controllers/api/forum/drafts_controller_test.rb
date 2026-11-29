require_relative "../base_test_case"

class API::Forum::DraftsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_draft_path, args: 1

  test "saves, returns and deletes a draft" do
    setup_user

    get api_forum_draft_path("new-thread"), headers: @headers, as: :json
    assert_response :not_found

    put api_forum_draft_path("new-thread"), params: { title: "Draft", tag_names: ["ruby"], content_markdown: "Hi" },
      headers: @headers, as: :json
    assert_response :ok

    get api_forum_draft_path("new-thread"), headers: @headers, as: :json
    draft = response.parsed_body["draft"]
    assert_equal ["new-thread", "Draft", ["ruby"], "Hi"], draft.values_at("key", "title", "tag_names", "content_markdown")

    delete api_forum_draft_path("new-thread"), headers: @headers, as: :json
    assert_response :ok
    refute Forum::Draft.exists?
  end

  test "users only see their own drafts" do
    create :forum_draft, key: "new-thread"
    setup_user

    get api_forum_draft_path("new-thread"), headers: @headers, as: :json

    assert_response :not_found
  end

  test "rejects unknown keys" do
    setup_user

    put api_forum_draft_path("something-else"), params: { content_markdown: "Hi" }, headers: @headers, as: :json

    assert_response :bad_request
  end

  test "saving has its own allowance, apart from the site-wide limit" do
    setup_user
    Rails.cache.write("rate-limit:#{@current_user.id}", 60)

    put api_forum_draft_path("new-thread"), params: { content_markdown: "x" }, headers: @headers, as: :json
    assert_response :ok

    Rails.cache.write("rate-limit:forum_drafts:#{@current_user.id}", 120)
    put api_forum_draft_path("new-thread"), params: { content_markdown: "x" }, headers: @headers, as: :json
    assert_response :too_many_requests
  end
end

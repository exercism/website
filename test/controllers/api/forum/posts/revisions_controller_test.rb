require_relative "../../base_test_case"

class API::Forum::Posts::RevisionsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_post_revisions_path, args: 1

  test "lists earlier versions" do
    setup_user
    post_record = create :forum_post, user: @current_user, content_markdown: "First"
    Forum::Post::Update.(post_record, @current_user, "Second")

    get api_forum_post_revisions_path(post_record), headers: @headers, as: :json

    assert_response :ok
    revisions = response.parsed_body["revisions"]
    assert_equal([[1, "First"]], revisions.map { |r| [r["number"], r["content_markdown"]] })
    assert_equal @current_user.handle, revisions.first["author"]["handle"]
  end
end

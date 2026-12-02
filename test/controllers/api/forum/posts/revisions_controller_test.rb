require_relative "../../base_test_case"

class API::Forum::Posts::RevisionsControllerTest < API::BaseTestCase
  # The first request signs the user in with a session cookie, and a signed-in
  # session wins over a token. Each user needs a new session.
  def setup_user(user = nil)
    reset!
    super
  end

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

  test "a signed-out visitor can read the history, which is never cached" do
    post_record = create :forum_post, content_markdown: "First"
    Forum::Post::Update.(post_record, post_record.user, "Second")

    get api_forum_post_revisions_path(post_record), as: :json

    assert_response :ok
    assert_equal 1, response.parsed_body["revisions"].size
    assert_equal "private, no-store", response.headers["Cache-Control"]
  end

  test "a post in a staff-only thread is a 404 for everyone but staff" do
    post_record = create :forum_post, thread: create(:forum_thread, category: create(:forum_category, :staff_only))

    get api_forum_post_revisions_path(post_record), as: :json
    assert_response :not_found

    setup_user
    get api_forum_post_revisions_path(post_record), headers: @headers, as: :json
    assert_response :not_found

    setup_user(create(:user, roles: [:maintainer_admin]))
    get api_forum_post_revisions_path(post_record), headers: @headers, as: :json
    assert_response :ok
  end

  test "a deleted post's history is a 404 for everyone but staff, its author included" do
    post_record = create :forum_post, deleted_at: Time.current

    get api_forum_post_revisions_path(post_record), as: :json
    assert_response :not_found

    setup_user(post_record.user)
    get api_forum_post_revisions_path(post_record), headers: @headers, as: :json
    assert_response :not_found

    setup_user(create(:user, roles: [:maintainer_admin]))
    get api_forum_post_revisions_path(post_record), headers: @headers, as: :json
    assert_response :ok
  end

  test "a post in a deleted thread is a 404 for everyone but staff" do
    thread = create :forum_thread, deleted_at: Time.current
    post_record = create(:forum_post, thread:, user: thread.user)

    setup_user(thread.user)
    get api_forum_post_revisions_path(post_record), headers: @headers, as: :json
    assert_response :not_found

    setup_user(create(:user, roles: [:maintainer_admin]))
    get api_forum_post_revisions_path(post_record), headers: @headers, as: :json
    assert_response :ok
  end
end

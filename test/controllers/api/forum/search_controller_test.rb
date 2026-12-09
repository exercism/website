require_relative "../base_test_case"

class API::Forum::SearchControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_search_path

  setup do
    # Trusted authors' posts aren't held for moderation.
    @author = create :user, roles: [:staff]
    @ruby = Forum::Category.find(:programming)
    @staff = Forum::Category.find(:building_moderators)
    @older = create_thread("Borrow checker trouble", "The borrow checker stops my code compiling.")
    @newer = create_thread("Help with lifetimes", "The borrow checker rejects my function.")
    @older.update_columns(created_at: Time.utc(2026, 12, 1, 12))
    @older.posts.update_all(created_at: Time.utc(2026, 12, 1, 12))
    @newer.update_columns(created_at: Time.utc(2026, 12, 4, 12))
    @newer.posts.update_all(created_at: Time.utc(2026, 12, 4, 12))
    create_thread("Borrow checker for staff", "Secret plans about the borrow checker", category: @staff)
  end

  test "gives each matching thread as the post that matched, in the posts feed shape" do
    setup_user

    get api_forum_search_path(q: "borrow checker"), headers: @headers, as: :json

    assert_response :ok
    posts = response.parsed_body["results"]
    assert_equal [@older.id, @newer.id].sort, posts.map { |p| p.dig("thread", "id") }.sort
    post = posts.find { |p| p.dig("thread", "id") == @older.id }
    assert_equal @older.first_post.id, post["id"]
    assert_equal JSON.parse(Forum::SerializeFeedPost.(@older.first_post, @current_user).to_json), post
    assert_equal 2, response.parsed_body.dig("meta", "total_count")
  end

  test "after and before keep the days from the start of after to the start of before" do
    setup_user

    get api_forum_search_path(q: "borrow checker", after: "2026-12-02"), headers: @headers, as: :json
    assert_equal([@newer.id], response.parsed_body["results"].map { |p| p.dig("thread", "id") })

    get api_forum_search_path(q: "borrow checker", before: "2026-12-02"), headers: @headers, as: :json
    assert_equal([@older.id], response.parsed_body["results"].map { |p| p.dig("thread", "id") })

    get api_forum_search_path(q: "borrow checker", after: "2026-12-04", before: "2026-12-05"), headers: @headers, as: :json
    assert_equal([@newer.id], response.parsed_body["results"].map { |p| p.dig("thread", "id") })

    get api_forum_search_path(q: "borrow checker", after: "2026-12-02", before: "2026-12-04"), headers: @headers, as: :json
    assert_empty response.parsed_body["results"]
  end

  test "refuses dates that aren't YYYY-MM-DD" do
    setup_user

    get api_forum_search_path(q: "borrow checker", after: "yesterday"), headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "forum_invalid_date", response.parsed_body.dig("error", "type")
    assert_equal "Dates must be written as YYYY-MM-DD.", response.parsed_body.dig("error", "message")
  end

  test "filters by category and track" do
    setup_user
    track = create :track, :random_slug
    @newer.update!(track:)

    get api_forum_search_path(q: "borrow checker", track: track.slug), headers: @headers, as: :json
    assert_equal([@newer.id], response.parsed_body["results"].map { |p| p.dig("thread", "id") })

    get api_forum_search_path(q: "borrow checker", category: @ruby.path_slug), headers: @headers, as: :json
    assert_equal 2, response.parsed_body["results"].size

    get api_forum_search_path(q: "borrow checker", category: Forum::Category.find(:off_topic).path_slug), headers: @headers, as: :json
    assert_empty response.parsed_body["results"]

    get api_forum_search_path(q: "borrow checker", track: "nope"), headers: @headers, as: :json
    assert_response :not_found
  end

  test "never searches deleted threads, even for moderators" do
    setup_user create(:user, roles: [:moderator])
    Forum::Thread::Delete.(@older)

    get api_forum_search_path(q: "borrow checker"), headers: @headers, as: :json
    titles = response.parsed_body["results"].map { |p| p.dig("thread", "title") }
    assert_includes titles, "Help with lifetimes"
    refute_includes titles, "Borrow checker trouble"
  end

  test "searches the Moderators category for moderators" do
    setup_user create(:user, roles: [:moderator])

    get api_forum_search_path(q: "secret plans"), headers: @headers, as: :json
    assert_equal(["Borrow checker for staff"], response.parsed_body["results"].map { |p| p.dig("thread", "title") })

    get api_forum_search_path(q: "secret plans", category: @staff.path_slug), headers: @headers, as: :json
    assert_response :ok
    assert_equal 1, response.parsed_body["results"].size
  end

  test "never searches the Moderators category for normal users" do
    setup_user create(:user)

    get api_forum_search_path(q: "secret plans"), headers: @headers, as: :json
    assert_empty response.parsed_body["results"]

    get api_forum_search_path(q: "secret plans", category: @staff.path_slug), headers: @headers, as: :json
    assert_response :not_found
  end

  test "pages the results" do
    setup_user

    get api_forum_search_path(q: "borrow checker", per_page: 1, page: 2), headers: @headers, as: :json

    assert_equal 1, response.parsed_body["results"].size
    assert_equal({ "current_page" => 2, "total_count" => 2, "total_pages" => 2 }, response.parsed_body["meta"])
  end

  test "reads filters in the query" do
    setup_user
    track = create :track, :random_slug
    @newer.update!(track:)

    get api_forum_search_path(q: "borrow checker track:#{track.slug}"), headers: @headers, as: :json
    assert_equal([@newer.id], response.parsed_body["results"].map { |p| p.dig("thread", "id") })

    get api_forum_search_path(q: "status:resolved"), headers: @headers, as: :json
    assert_empty response.parsed_body["results"]

    get api_forum_search_path(q: "track:#{track.slug}"), headers: @headers, as: :json
    assert_equal([@newer.id], response.parsed_body["results"].map { |p| p.dig("thread", "id") })
  end

  test "finds nothing without a query" do
    setup_user

    get api_forum_search_path, headers: @headers, as: :json

    assert_response :ok
    assert_empty response.parsed_body["results"]
  end

  private
  def create_thread(title, body, category: @ruby)
    Forum::Thread::Create.(@author, category, title, body)
  end
end

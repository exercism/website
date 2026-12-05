require_relative "../base_test_case"

# InnoDB adds rows to a FULLTEXT index only when their transaction commits, so
# these tests run outside the usual test transaction and clean up after
# themselves (see Forum::Thread::SearchTest).
class API::Forum::SearchControllerTest < API::BaseTestCase
  self.use_transactional_tests = false

  guard_incorrect_token! :api_forum_search_path

  setup do
    %w[forum_threads forum_posts].each { |table| ActiveRecord::Base.connection.execute("OPTIMIZE TABLE #{table}") }

    @author = create :user
    @ruby = create :forum_category, slug: "ruby-#{SecureRandom.hex(3)}"
    @staff = create :forum_category, :staff_only
    @older = create_thread("Borrow checker trouble", "The borrow checker stops my code compiling.")
    @newer = create_thread("Help with lifetimes", "The borrow checker rejects my function.")
    @older.update_columns(created_at: Time.utc(2026, 12, 1, 12))
    @older.posts.update_all(created_at: Time.utc(2026, 12, 1, 12))
    @newer.update_columns(created_at: Time.utc(2026, 12, 4, 12))
    @newer.posts.update_all(created_at: Time.utc(2026, 12, 4, 12))
    create_thread("Borrow checker for staff", "Secret plans about the borrow checker", category: @staff)
  end

  teardown do
    Forum::Thread.update_all(resolution_post_id: nil)
    [Forum::ThreadReading, Forum::Like, Forum::PostRevision, Forum::ThreadWatch, Forum::Post, Forum::Thread].each(&:delete_all)
    Forum::Category.where.not(parent_id: nil).delete_all
    Forum::Category.delete_all
    User::AuthToken.delete_all
    [@author, @current_user].compact.each do |user|
      user.avatar.purge
      user.destroy!
    end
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

  test "after and before keep the days between them, both included" do
    setup_user

    get api_forum_search_path(q: "borrow checker", after: "2026-12-02"), headers: @headers, as: :json
    assert_equal([@newer.id], response.parsed_body["results"].map { |p| p.dig("thread", "id") })

    get api_forum_search_path(q: "borrow checker", before: "2026-12-01"), headers: @headers, as: :json
    assert_equal([@older.id], response.parsed_body["results"].map { |p| p.dig("thread", "id") })

    get api_forum_search_path(q: "borrow checker", after: "2026-12-04", before: "2026-12-04"), headers: @headers, as: :json
    assert_equal([@newer.id], response.parsed_body["results"].map { |p| p.dig("thread", "id") })

    get api_forum_search_path(q: "borrow checker", after: "2026-12-02", before: "2026-12-03"), headers: @headers, as: :json
    assert_empty response.parsed_body["results"]
  end

  test "refuses dates that aren't YYYY-MM-DD" do
    setup_user

    get api_forum_search_path(q: "borrow checker", after: "yesterday"), headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "forum_invalid_date", response.parsed_body.dig("error", "type")
  end

  test "filters by category and track" do
    setup_user
    track = create :track, :random_slug
    @newer.update!(track:)

    get api_forum_search_path(q: "borrow checker", track: track.slug), headers: @headers, as: :json
    assert_equal([@newer.id], response.parsed_body["results"].map { |p| p.dig("thread", "id") })

    get api_forum_search_path(q: "borrow checker", category: @ruby.path_slug), headers: @headers, as: :json
    assert_equal 2, response.parsed_body["results"].size

    get api_forum_search_path(q: "borrow checker", category: create(:forum_category).path_slug), headers: @headers, as: :json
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

  test "searches staff-only categories for moderators" do
    setup_user create(:user, roles: [:moderator])

    get api_forum_search_path(q: "secret plans"), headers: @headers, as: :json
    assert_equal(["Borrow checker for staff"], response.parsed_body["results"].map { |p| p.dig("thread", "title") })

    get api_forum_search_path(q: "secret plans", category: @staff.path_slug), headers: @headers, as: :json
    assert_response :ok
    assert_equal 1, response.parsed_body["results"].size
  end

  test "never searches staff-only categories for normal users" do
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

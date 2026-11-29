require_relative "../base_test_case"

# The public forum endpoints must return the same body to every visitor and
# be cacheable: public cache headers and no Set-Cookie.
class API::Forum::PublicEndpointsTest < API::BaseTestCase
  setup do
    @category = create :forum_category, slug: "general", name: "General"
    @staff_category = create :forum_category, :staff_only, slug: "staff"
    @thread = create :forum_thread, category: @category, title: "Hello forum"
    create :forum_post, thread: @thread
    @staff_thread = create :forum_thread, category: @staff_category, title: "Staff only thread"
    @thread.thread_tags.create!(tag: create(:forum_tag, name: "ruby"))
  end

  test "categories leave out staff-only ones and are cacheable" do
    get api_forum_categories_path, as: :json

    assert_response :ok
    assert_public_cache
    assert_equal(["general"], response.parsed_body["categories"].map { |c| c["slug"] })
  end

  test "tags are cacheable" do
    get api_forum_tags_path, as: :json

    assert_response :ok
    assert_public_cache
    assert_equal [{ "name" => "ruby", "threads_count" => 1 }], response.parsed_body["tags"]
  end

  test "thread list is the same for a signed-in user and cacheable" do
    get api_forum_threads_path, as: :json
    anonymous = response.body
    assert_public_cache

    setup_user(create(:user, roles: [:admin]))
    get api_forum_threads_path, headers: @headers, as: :json

    assert_equal anonymous, response.body
    assert_equal([@thread.id], response.parsed_body["results"].map { |t| t["id"] })
    assert_equal({ "current_page" => 1, "total_count" => 1, "total_pages" => 1 }, response.parsed_body["meta"])
  end

  test "thread list filters by category and tag" do
    get api_forum_threads_path(category: "general", tag: "ruby"), as: :json

    assert_response :ok
    assert_equal([@thread.id], response.parsed_body["results"].map { |t| t["id"] })
  end

  test "unknown category and tag give private 404s" do
    get api_forum_threads_path(category: "nope"), as: :json
    assert_response :not_found
    assert_private

    get api_forum_threads_path(tag: "nope"), as: :json
    assert_response :not_found
    assert_private
  end

  test "a staff-only category is a 404 for everyone but staff, and never cached" do
    get api_forum_threads_path(category: "staff"), as: :json
    assert_response :not_found
    assert_private

    setup_user
    get api_forum_threads_path(category: "staff"), headers: @headers, as: :json
    assert_response :not_found

    # A bearer token signs the session in, so start a fresh one for the next user.
    reset!
    setup_user(create(:user, roles: [:maintainer_admin]))
    get api_forum_threads_path(category: "staff"), headers: @headers, as: :json
    assert_response :ok
    assert_private
    assert_equal([@staff_thread.id], response.parsed_body["results"].map { |t| t["id"] })
  end

  test "thread shows a page of posts and is cacheable" do
    get api_forum_thread_path(@thread), as: :json

    assert_response :ok
    assert_public_cache
    body = response.parsed_body
    assert_equal "Hello forum", body["thread"]["title"]
    assert_nil body["thread"]["solution_post"]
    assert_equal([1], body["posts"].map { |p| p["number"] })
    assert_equal({ "current_page" => 1, "total_count" => 1, "total_pages" => 1 }, body["meta"])
  end

  test "post_number returns the page that holds the post" do
    21.times { create :forum_post, thread: @thread }

    get api_forum_thread_path(@thread, post_number: 22), as: :json

    assert_equal 2, response.parsed_body["meta"]["current_page"]
    assert_equal([21, 22], response.parsed_body["posts"].map { |p| p["number"] })
  end

  test "a staff-only thread is shown privately to staff only" do
    get api_forum_thread_path(@staff_thread), as: :json
    assert_response :not_found
    assert_private

    setup_user(create(:user, roles: [:admin]))
    get api_forum_thread_path(@staff_thread), headers: @headers, as: :json
    assert_response :ok
    assert_private
  end

  test "search is cacheable and needs a query" do
    get api_forum_search_path(q: "hello"), as: :json
    assert_response :ok
    assert_public_cache
    assert_equal({ "current_page" => 1, "total_count" => 0, "total_pages" => 0 }, response.parsed_body["meta"])

    get api_forum_search_path, as: :json
    assert_response :bad_request
    assert_private
  end

  test "search will not search a staff-only category" do
    setup_user(create(:user, roles: [:admin]))
    get api_forum_search_path(q: "staff", category: "staff"), headers: @headers, as: :json

    assert_response :not_found
  end

  private
  def assert_public_cache
    assert_includes response.headers["Cache-Control"], "public"
    assert_nil response.headers["Set-Cookie"]
  end

  def assert_private
    assert_equal "private, no-store", response.headers["Cache-Control"]
  end
end

require_relative "../base_test_case"

class API::Forum::QuickSearchControllerTest < API::BaseTestCase
  setup do
    @category = create :forum_category, name: "Ruby talk", slug: "ruby-talk"
    @thread = Forum::Thread::Create.(create(:user), @category, "Borrow checker trouble", "The borrow checker stops my code.")
  end

  test "gives a few matching threads, for a signed-out visitor too" do
    get api_forum_quick_search_path(q: "borrow checker"), as: :json

    assert_response :ok
    assert_equal [
      { "id" => @thread.id, "title" => "Borrow checker trouble", "path" => "/forum/t/#{@thread.slug}/#{@thread.id}",
        "category" => "Ruby talk", "is_resolved" => false }
    ], response.parsed_body["threads"]
    assert_empty response.parsed_body["suggestions"]
  end

  test "reads filters in the text" do
    get api_forum_quick_search_path(q: "status:resolved"), as: :json

    assert_empty response.parsed_body["threads"]
  end

  test "suggests categories after a hash" do
    get api_forum_quick_search_path(q: "borrow #ruby"), as: :json

    assert_equal [{ "kind" => "category", "label" => "Ruby talk", "insert" => "#ruby-talk" }], response.parsed_body["suggestions"]
    assert_empty response.parsed_body["threads"]
  end

  test "suggests tracks after track:" do
    track = create :track, :random_slug, title: "Zebra"

    get api_forum_quick_search_path(q: "track:zeb"), as: :json

    assert_equal [{ "kind" => "track", "label" => "Zebra", "insert" => "track:#{track.slug}" }], response.parsed_body["suggestions"]
  end

  test "suggests users after @" do
    user = create :user, handle: "quick-alice"

    get api_forum_quick_search_path(q: "@quick-al"), as: :json

    assert_equal [{ "kind" => "user", "label" => "@#{user.handle}", "insert" => "@#{user.handle}" }],
      response.parsed_body["suggestions"]
  end

  test "suggests nothing once the word is finished" do
    get api_forum_quick_search_path(q: "#ruby "), as: :json

    assert_empty response.parsed_body["suggestions"]
  end

  test "leaves out staff-only categories for everyone but moderators" do
    create :forum_category, :staff_only, name: "Staff room", slug: "staff-room"

    get api_forum_quick_search_path(q: "#staff"), as: :json
    assert_empty response.parsed_body["suggestions"]

    setup_user create(:user, roles: [:moderator])
    get api_forum_quick_search_path(q: "#staff"), headers: @headers, as: :json
    assert_equal(["Staff room"], response.parsed_body["suggestions"].map { |s| s["label"] })
  end

  test "finds nothing for no text" do
    get api_forum_quick_search_path, as: :json

    assert_response :ok
    assert_empty response.parsed_body["threads"]
  end
end

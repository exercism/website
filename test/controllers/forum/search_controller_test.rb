require "test_helper"

class Forum::SearchControllerTest < ActionDispatch::IntegrationTest
  test "has no results without a query" do
    get forum_search_path

    assert_response :ok
    assert_inertia_component "Forum/Search/Index"
    assert_inertia_props(results: nil, query: { q: "", category: nil, track: nil, resolved: false, after: nil, before: nil })
  end

  test "searches with the filters" do
    category = create :forum_category, slug: "general"
    track = create :track, :random_slug
    thread = create :forum_thread, title: "Hello forum"
    create(:forum_post, thread:)
    Forum::Thread::Search.expects(:call).
      with("hello", category:, track:, resolved: true, user: nil,
        after: Date.new(2026, 12, 1), before: Date.new(2026, 12, 5), page: "2").
      returns(Forum::Thread.where(id: thread.id).page(1))

    get forum_search_path(q: " hello ", category: "general", track: track.slug, resolved: "1", after: "2026-12-01",
      before: "2026-12-05", page: 2)

    assert_inertia_props(query: { q: "hello", category: "general", track: track.slug, resolved: true,
                                  after: "2026-12-01", before: "2026-12-05" })
    assert_equal([thread.id], inertia.props[:results][:results].map { |r| r[:thread][:id] })
  end

  test "ignores dates that aren't YYYY-MM-DD" do
    Forum::Thread::Search.expects(:call).
      with("hello", category: nil, track: nil, resolved: nil, user: nil, after: nil, before: nil, page: nil).
      returns(Forum::Thread.none.page(1))

    get forum_search_path(q: "hello", after: "yesterday", before: "2026-13-45")

    assert_inertia_props(query: { q: "hello", category: nil, track: nil, resolved: false, after: nil, before: nil })
  end

  test "a track that doesn't exist matches nothing" do
    get forum_search_path(q: "hello", track: "nope")

    assert_response :ok
    assert_equal 0, inertia.props[:results][:meta][:totalCount]
  end

  test "moderators can search a staff-only category" do
    create :forum_category, :staff_only, slug: "staff"
    sign_in! create(:user, roles: [:moderator])

    get forum_search_path(q: "hello", category: "staff")

    assert_response :ok
  end

  test "normal users and signed-out visitors can't search a staff-only category" do
    create :forum_category, :staff_only, slug: "staff"

    get forum_search_path(q: "hello", category: "staff")
    assert_response :not_found

    sign_in! create(:user)
    get forum_search_path(q: "hello", category: "staff")
    assert_response :not_found
  end

  test "searches with the viewer" do
    user = create :user
    sign_in! user
    Forum::Thread::Search.expects(:call).with { |_q, **opts| opts[:user] == user }.returns(Forum::Thread.none.page(1))

    get forum_search_path(q: "hello")

    assert_response :ok
  end

  test "is never cached" do
    Forum::SearchController.any_instance.expects(:cache_public_action!).never

    get forum_search_path(q: "hello")
  end
end

require "test_helper"

class Forum::SearchControllerTest < ActionDispatch::IntegrationTest
  test "has no results without a query" do
    get forum_search_path

    assert_response :ok
    assert_inertia_component "Forum/Search/Index"
    assert_inertia_props(results: nil, query: { q: "" })
  end

  test "searches with the text of the query, the viewer and the page" do
    thread = create :forum_thread, title: "Hello forum"
    create(:forum_post, thread:)
    Forum::Thread::Search.expects(:call).
      with("hello track:ruby", user: nil, page: "2").
      returns(Forum::Thread.where(id: thread.id).page(1))

    get forum_search_path(q: " hello track:ruby ", page: 2)

    assert_inertia_props(query: { q: "hello track:ruby" })
    assert_equal([thread.id], inertia.props[:results][:results].map { |r| r[:thread][:id] })
  end

  test "lists threads for a search that is only filters" do
    ruby = create :track, :random_slug
    thread = create :forum_thread, title: "Hello forum", track: ruby
    create(:forum_post, thread:)
    create(:forum_post, thread: create(:forum_thread, title: "Other thread"))

    get forum_search_path(q: "track:#{ruby.slug}")

    assert_equal([thread.id], inertia.props[:results][:results].map { |r| r[:thread][:id] })
  end

  test "a track that doesn't exist matches nothing" do
    get forum_search_path(q: "hello track:nope")

    assert_response :ok
    assert_equal 0, inertia.props[:results][:meta][:totalCount]
  end

  test "moderators can search the moderators' category" do
    thread = create :forum_thread, title: "Hello staff", category: Forum::Category.find(:building_moderators)
    create(:forum_post, thread:, content_markdown: "hello")
    sign_in! create(:user, roles: [:moderator])

    get forum_search_path(q: "hello #building-exercism:moderators")

    assert_equal([thread.id], inertia.props[:results][:results].map { |r| r[:thread][:id] })
  end

  test "normal users and signed-out visitors find nothing in the moderators' category" do
    thread = create :forum_thread, title: "Hello staff", category: Forum::Category.find(:building_moderators)
    create(:forum_post, thread:, content_markdown: "hello")

    get forum_search_path(q: "hello #building-exercism:moderators")
    assert_equal 0, inertia.props[:results][:meta][:totalCount]

    sign_in! create(:user)
    get forum_search_path(q: "hello #building-exercism:moderators")
    assert_equal 0, inertia.props[:results][:meta][:totalCount]
  end

  test "only maintainer admins find threads in the maintainer admins' category" do
    thread = create :forum_thread, title: "Hello admins", category: Forum::Category.find(:building_maintainer_admins)
    create(:forum_post, thread:, content_markdown: "hello")

    sign_in! create(:user, roles: [:moderator])
    get forum_search_path(q: "hello")
    assert_equal 0, inertia.props[:results][:meta][:totalCount]

    sign_in! create(:user, roles: [:maintainer_admin])
    get forum_search_path(q: "hello")
    assert_equal([thread.id], inertia.props[:results][:results].map { |r| r[:thread][:id] })
  end

  test "is never cached" do
    Forum::SearchController.any_instance.expects(:cache_public_action!).never

    get forum_search_path(q: "hello")
  end
end

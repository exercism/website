require "test_helper"

# Every forum page renders on the server, for every visitor, as every Inertia
# page does. WebMock stands in for the SSR server.
class Forum::SsrTest < ActionDispatch::IntegrationTest
  SSR_URL = "http://localhost:13714/render".freeze
  SSR_BODY = '<div data-server-rendered="true" id="app">Rendered on the server</div>'.freeze

  def stub_ssr
    InertiaRails::Configuration.any_instance.stubs(:ssr_bundle).returns(nil)
    stub_request(:post, SSR_URL).to_return(body: { head: [], body: SSR_BODY }.to_json)
  end

  test "the public pages render on the server for a signed-out visitor" do
    stub_ssr
    category = Forum::Category.find(:programming)
    thread = create(:forum_thread, category: category)

    [
      forum_root_path,
      forum_category_path(category),
      forum_search_path(q: "hello"),
      forum_thread_path(thread.slug, thread)
    ].each do |path|
      get path

      assert_response :ok, path
      assert_includes response.body, SSR_BODY, path
    end
  end

  test "the public pages render on the server for a signed-in user" do
    stub_ssr
    sign_in!

    get forum_root_path

    assert_includes response.body, SSR_BODY
  end

  test "the composer pages render on the server" do
    stub_ssr
    sign_in!
    thread = create :forum_thread

    [
      forum_new_thread_path,
      forum_new_thread_reply_path(thread.slug, thread)
    ].each do |path|
      get path

      assert_response :ok, path
      assert_includes response.body, SSR_BODY, path
    end
  end

  test "a thread's head tags have its title and canonical URL" do
    thread = create :forum_thread, title: "Hello forum"

    get forum_thread_path(thread.slug, thread)

    props = inertia.props[:meta]
    assert_equal "Hello forum | Exercism", props["title"]
    assert_equal "http://test.exercism.org#{forum_thread_path(thread.slug, thread)}", props["canonicalUrl"]
  end

  test "each page of a thread names itself as canonical, and a post's URL names the page that holds it" do
    thread = create :forum_thread
    (Forum::Post::PER_PAGE + 1).times { create(:forum_post, thread:) }
    thread_url = "http://test.exercism.org#{forum_thread_path(thread.slug, thread)}"

    get forum_thread_path(thread.slug, thread, page: 1)
    assert_equal thread_url, inertia.props[:meta]["canonicalUrl"]

    get forum_thread_path(thread.slug, thread, page: 2)
    assert_equal "#{thread_url}?page=2", inertia.props[:meta]["canonicalUrl"]

    get forum_thread_post_path(thread.slug, thread, Forum::Post::PER_PAGE + 1)
    assert_equal "#{thread_url}?page=2", inertia.props[:meta]["canonicalUrl"]

    get "/de#{forum_thread_path(thread.slug, thread, page: 2)}"
    assert_equal "#{thread_url}?page=2", inertia.props[:meta]["canonicalUrl"]
  end

  test "a thread's breadcrumbs end at the thread's first page on every page" do
    thread = create :forum_thread
    (Forum::Post::PER_PAGE + 1).times { create(:forum_post, thread:) }

    get forum_thread_path(thread.slug, thread, page: 2)

    last = JSON.parse(inertia.props[:meta]["structuredData"])["itemListElement"].last
    assert_equal "http://test.exercism.org#{forum_thread_path(thread.slug, thread)}", last["item"]
  end

  test "a thread's head tags have its breadcrumbs as structured data" do
    area = Forum::Category.find(:support_content)
    track = create :track, :random_slug, title: "Ruby"
    exercise = create(:practice_exercise, track:, slug: "bob", title: "Bob")
    thread = create :forum_thread, category: area, track:, exercise:, title: "</script> Hello"

    get forum_thread_path(thread.slug, thread)

    json = inertia.props[:meta]["structuredData"]
    refute_includes json, "</script>"
    data = JSON.parse(json)
    assert_equal "BreadcrumbList", data["@type"]
    base = "http://test.exercism.org"
    assert_equal([
                   ["Forum", "#{base}/forum"],
                   ["Bugs, problems and questions", "#{base}/forum/support"],
                   ["Exercises & Content", "#{base}/forum/support/exercises-and-content"],
                   ["Ruby", "#{base}/forum/support/exercises-and-content/#{track.slug}"],
                   ["Bob", "#{base}/forum/support/exercises-and-content/#{track.slug}/bob"],
                   ["</script> Hello", "#{base}#{forum_thread_path(thread.slug, thread)}"]
                 ], data["itemListElement"].map { |item| [item["name"], item["item"]] })
    assert_equal (1..6).to_a, data["itemListElement"].pluck("position")
  end

  test "a Translation thread's breadcrumbs end with its language" do
    thread = create :forum_thread, category: Forum::Category.find(:support_translation), locale: "de"

    get forum_thread_path(thread.slug, thread)

    crumbs = JSON.parse(inertia.props[:meta]["structuredData"])["itemListElement"].map { |item| [item["name"], item["item"]] }
    assert_equal ["Deutsch (German)", "http://test.exercism.org/forum/support/translation/de"], crumbs[3]
  end

  test "a thread's breadcrumbs leave out a track in a category that isn't about tracks" do
    thread = create :forum_thread, category: Forum::Category.find(:off_topic), track: create(:track, :random_slug)

    get forum_thread_path(thread.slug, thread)

    names = JSON.parse(inertia.props[:meta]["structuredData"])["itemListElement"].pluck("name")
    assert_equal ["Forum", "Off-topic", thread.title], names
  end
end

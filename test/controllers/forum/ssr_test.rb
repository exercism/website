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
    category = create :forum_category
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

  test "a thread's head tags have its breadcrumbs as structured data" do
    category = create :forum_category, slug: "bugs", name: "Bugs", track_specific: true
    area = create :forum_category, slug: "translation", name: "Translation", parent: category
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
                   ["Bugs", "#{base}/forum/bugs"],
                   ["Translation", "#{base}/forum/bugs/translation"],
                   ["Ruby", "#{base}/forum/bugs/translation/#{track.slug}"],
                   ["Bob", "#{base}/forum/bugs/translation/#{track.slug}/bob"],
                   ["</script> Hello", "#{base}#{forum_thread_path(thread.slug, thread)}"]
                 ], data["itemListElement"].map { |item| [item["name"], item["item"]] })
    assert_equal (1..6).to_a, data["itemListElement"].pluck("position")
  end

  test "a thread's breadcrumbs leave out a track in a category that isn't about tracks" do
    category = create :forum_category, slug: "plain", name: "Plain"
    thread = create :forum_thread, category:, track: create(:track, :random_slug)

    get forum_thread_path(thread.slug, thread)

    names = JSON.parse(inertia.props[:meta]["structuredData"])["itemListElement"].pluck("name")
    assert_equal ["Forum", "Plain", thread.title], names
  end
end

require "test_helper"

# Every forum page that a signed-out visitor can reach renders on the server,
# for every visitor. The composer pages need sign-in, so they render in the
# browser. WebMock stands in for the SSR server.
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
    create(:forum_tag, name: "ruby")

    [
      forum_root_path,
      forum_category_path(category.slug),
      forum_tag_path("ruby"),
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

  test "the composer pages render in the browser" do
    InertiaRails::Configuration.any_instance.expects(:ssr_bundle).never
    sign_in!
    thread = create :forum_thread

    get forum_new_thread_path
    refute_includes response.body, SSR_BODY

    get forum_new_thread_reply_path(thread.slug, thread)
    refute_includes response.body, SSR_BODY

    assert_not_requested :post, SSR_URL
  end

  test "a thread's head tags have its title and canonical URL" do
    thread = create :forum_thread, title: "Hello forum"

    get forum_thread_path(thread.slug, thread)

    props = inertia.props[:meta]
    assert_equal "Hello forum | Exercism", props["title"]
    assert_equal "http://test.exercism.org#{forum_thread_path(thread.slug, thread)}", props["canonicalUrl"]
  end
end

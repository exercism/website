require "test_helper"

# The forum's interface is translated, like the rest of the site, and every
# page has a locale-prefixed URL. Posts aren't translated.
class Forum::LocalisationTest < ActionDispatch::IntegrationTest
  SSR_URL = "http://localhost:13714/render".freeze
  SSR_BODY = '<div data-server-rendered="true" id="app">Rendered on the server</div>'.freeze

  setup do
    # rubocop:disable Style/FormatStringToken
    I18n.backend.store_translations(:de, forum: {
      title: "%{heading} | Exercism",
      categories: { names: { programming: "Programmierung" } }
    })
    # rubocop:enable Style/FormatStringToken
  end

  test "the routes take a locale prefix" do
    thread = create :forum_thread

    {
      "/de/forum" => "threads#index",
      "/de/forum/programming/ruby" => "threads#index",
      "/de/forum/search" => "search#index",
      "/de/forum/new" => "threads#new",
      "/de/forum/t/#{thread.slug}/#{thread.id}" => "threads#show",
      "/de/forum/t/#{thread.slug}/#{thread.id}/3" => "threads#show",
      "/de/forum/t/#{thread.slug}/#{thread.id}/reply" => "posts#new"
    }.each do |path, action|
      controller, action = action.split("#")
      recognized = Rails.application.routes.recognize_path(path)
      assert_equal ["forum/#{controller}", action, "de"], recognized.values_at(:controller, :action, :locale), path
    end
  end

  test "a page in another locale is in that locale, with the English URL as canonical" do
    category = Forum::Category.find(:programming)
    thread = create :forum_thread, category:, title: "Hallo Forum"

    get "/de/forum/t/#{thread.slug}/#{thread.id}"

    assert_response :ok
    assert_inertia_component "Forum/Threads/Show"
    assert_equal "Programmierung", inertia.props[:thread][:category][:name]
    assert_equal "Hallo Forum | Exercism", inertia.props[:meta]["title"]
    assert_equal "http://test.exercism.org/forum/t/#{thread.slug}/#{thread.id}", inertia.props[:meta]["canonicalUrl"]
    assert_empty inertia.props[:meta]["alternates"]
    assert_includes response.body, 'lang="de"'
  end

  test "a category's list in another locale has the category's translated name" do
    get "/de/forum/programming"

    assert_response :ok
    assert_equal "Programmierung", inertia.props[:category][:name]
    assert_equal "Programmierung | Exercism", inertia.props[:meta]["title"]
    assert_equal "http://test.exercism.org/forum/programming", inertia.props[:meta]["canonicalUrl"]
  end

  test "a thread's redirect to its right slug keeps the locale" do
    thread = create :forum_thread

    get "/de/forum/t/wrong-slug/#{thread.id}"

    assert_redirected_to "/de/forum/t/#{thread.slug}/#{thread.id}"
  end

  test "an old category slug redirects within the locale" do
    get "/de/forum/bugs-and-problems/translation"

    assert_redirected_to "/de/forum/support/translation"
  end

  test "English pages render on the server, and other locales in the browser" do
    InertiaRails::Configuration.any_instance.stubs(:ssr_bundle).returns(nil)
    stub_request(:post, SSR_URL).to_return(body: { head: [], body: SSR_BODY }.to_json)

    get "/forum"
    assert_includes response.body, SSR_BODY

    get "/de/forum"
    assert_response :ok
    refute_includes response.body, SSR_BODY
  end
end

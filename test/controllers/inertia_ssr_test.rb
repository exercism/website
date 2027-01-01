require "test_helper"

# Every page renders on the server. These tests stand in for the SSR server
# with WebMock. The test environment has no SSR bundle, so the tests that
# reach the SSR server clear the bundle setting, which makes the gem skip that
# check.
class InertiaSsrTest < ActionController::TestCase
  include Devise::Test::ControllerHelpers

  SSR_URL = "http://localhost:13714/render".freeze
  SSR_BODY = '<div data-server-rendered="true" id="app">Rendered on the server</div>'.freeze

  class Page < Inertia::Page
    component "About/Show"
    access :public
  end

  class FullWindowPage < Inertia::Page
    component "About/Show"
    access :private
    without_site_chrome
  end

  class StyledPage < Inertia::Page
    component "Forum/Threads/Index"
    access :public
  end

  class UndeclaredAccessPage < Inertia::Page
    component "About/Show"
  end

  class TestController < ApplicationController
    skip_before_action :authenticate_user!

    def show = render(inertia_page: Page.new)
    def full_window = render(inertia_page: FullWindowPage.new)
    def styled = render(inertia_page: StyledPage.new)
    def undeclared_access = render(inertia_page: UndeclaredAccessPage.new)
  end

  tests TestController

  setup do
    @routes = ActionDispatch::Routing::RouteSet.new.tap do |routes|
      routes.draw do
        get "show", to: "inertia_ssr_test/test#show"
        get "full_window", to: "inertia_ssr_test/test#full_window"
        get "styled", to: "inertia_ssr_test/test#styled"
        get "undeclared_access", to: "inertia_ssr_test/test#undeclared_access"
      end
    end
  end

  test "every page renders on the server" do
    stub_ssr_server

    get :show

    assert_requested :post, SSR_URL
    assert_includes response.body, SSR_BODY
    assert_select "#site-header"
    assert_select "#site-footer"

    # The page arrives already rendered, so it has no spinner
    assert_select ".c-inertia-loader", count: 0
  end

  test "a page renders in the browser behind a spinner if the SSR server fails" do
    stub_ssr_server(to_raise: Errno::ECONNREFUSED)
    Sentry.stubs(:capture_exception)

    get :show

    assert_response :ok
    assert_includes response.body, '<div id="app"></div>'

    # inertia-loader.css shows this spinner while the root above is empty
    assert_select "#app:empty ~ .c-inertia-loader .c-loading-suspense"
  end

  test "a page renders in the browser, without trying the SSR server, when DISABLE_INERTIA_SSR is set" do
    ENV["DISABLE_INERTIA_SSR"] = "true"
    InertiaRails::Configuration.any_instance.expects(:ssr_bundle).never
    get :show

    assert_response :ok
    assert_not_requested :post, SSR_URL
    assert_includes response.body, '<div id="app"></div>'
  ensure
    ENV.delete("DISABLE_INERTIA_SSR")
  end

  test "a page without site chrome leaves out the site header and footer" do
    stub_ssr_server

    get :full_window

    assert_response :ok
    assert_select "#site-header", count: 0
    assert_select "#site-footer", count: 0
  end

  test "the head loads the page's own CSS and JavaScript with the entrypoint" do
    stub_ssr_server
    entries = ViteRuby.instance.manifest.resolve_entries("~/pages/Forum/Threads/Index.tsx")

    get :styled

    # The page's CSS modules, so the page rendered on the server first paints
    # with its styles
    assert_operator entries[:stylesheets].size, :>, 0
    entries[:stylesheets].each do |path|
      assert_select "head link[rel=stylesheet][href=?]", path
    end
    entries[:scripts].each do |path|
      assert_select "head link[rel=modulepreload][href=?]", path
    end
  end

  test "a page that doesn't declare its access doesn't render" do
    error = assert_raises(Inertia::Page::MissingDeclarationError) { get :undeclared_access }

    assert_includes error.message, "must declare access :public or access :private"
  end

  private
  def stub_ssr_server(to_raise: nil)
    InertiaRails::Configuration.any_instance.stubs(:ssr_bundle).returns(nil)
    ssr_server = stub_request(:post, SSR_URL)
    to_raise ? ssr_server.to_raise(to_raise) : ssr_server.to_return(body: { head: [], body: SSR_BODY }.to_json)
  end
end

class InertiaAboutSsrTest < ActionDispatch::IntegrationTest
  SSR_URL = "http://localhost:13714/render".freeze

  setup do
    InertiaRails::Configuration.any_instance.stubs(:ssr_bundle).returns(nil)
  end

  test "/about renders on the server for visitors who are signed out" do
    stub_ssr

    get about_path

    assert_requested :post, SSR_URL
    assert_includes response.body, "Rendered on the server"
  end

  test "/about renders on the server for visitors who are signed in" do
    stub_ssr
    sign_in!

    get about_path

    assert_requested :post, SSR_URL
    assert_includes response.body, "Rendered on the server"
  end

  test "/about falls back to the browser and sends the error to Sentry if the SSR server is down" do
    stub_request(:post, SSR_URL).to_raise(Errno::ECONNREFUSED)

    Sentry.expects(:capture_exception).with do |error, options|
      error.is_a?(InertiaRails::SSRError) &&
        error.cause.is_a?(Errno::ECONNREFUSED) &&
        options[:tags] == { inertia_component: "About/Show", inertia_ssr_error_type: "connection" } &&
        options.dig(:contexts, :inertia_ssr, :component) == "About/Show"
    end

    assert_no_error_reported { get about_path }

    assert_response :ok
    assert_includes response.body, '<div id="app"></div>'
  end

  test "/about puts the head tags from the SSR server into the page's head, once" do
    stub_ssr(head: ['<title data-inertia="">About Exercism</title>',
                    '<meta data-inertia="description" name="description" content="About">'])

    get about_path

    assert_select "head title", count: 1, text: "About Exercism"
    assert_select "head meta[name=description]", count: 1
  end

  test "every page names its locale and catalog version, which the SSR server reads from its own file" do
    stub_ssr

    with_published_translations(hu: { frontend: { "test/ns": { hello: "Szia" } } }) do
      hash = TranslationRepo.frontend_catalog_hash(:hu)

      get "/hu/about"

      assert_requested(:post, SSR_URL) do |request|
        JSON.parse(request.body).dig("props", "i18n") == { "locale" => "hu", "catalogHash" => hash }
      end
      assert_select "meta[name='exercism-i18n-catalog'][content='/i18n/hu/frontend-#{hash}.json']"
      assert_equal File.binread(TranslationRepo.frontend_catalog_path(:hu)),
        File.binread(TranslationRepo.ssr_frontend_catalog_path(:hu, hash))

      get about_path

      assert_requested(:post, SSR_URL) do |request|
        JSON.parse(request.body).dig("props", "i18n") == { "locale" => "en", "catalogHash" => nil }
      end

      get "/hu/about", headers: { "X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version }

      refute response.parsed_body["props"].key?("i18n")
    end
  end

  private
  def stub_ssr(head: [])
    stub_request(:post, SSR_URL).to_return(
      body: { head:, body: '<div data-server-rendered="true" id="app">Rendered on the server</div>' }.to_json
    )
  end
end

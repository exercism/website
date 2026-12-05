require "test_helper"

# Server-side rendering is off unless a controller turns it on with
# inertia_ssr!. These tests stand in for the SSR server with WebMock. The
# test environment has no SSR bundle, so the tests that expect SSR clear the
# bundle setting, which makes the gem skip that check. The tests that expect
# no SSR check the gem never gets as far as looking for the bundle.
class InertiaSsrTest < ActionController::TestCase
  include Devise::Test::ControllerHelpers

  SSR_URL = "http://localhost:13714/render".freeze
  SSR_BODY = '<div data-server-rendered="true" id="app">Rendered on the server</div>'.freeze

  class PlainController < ApplicationController
    skip_before_action :authenticate_user!

    def show = render_inertia("About/Show")
  end

  class ConditionalController < PlainController
    inertia_ssr! only: :show, if: -> { params[:ssr] == "yes" }

    def index = render_inertia("About/Show")
  end

  setup do
    stub_request(:post, SSR_URL).to_return(body: { head: [], body: SSR_BODY }.to_json)

    @routes = ActionDispatch::Routing::RouteSet.new.tap do |routes|
      routes.draw do
        get "plain", to: "inertia_ssr_test/plain#show"
        get "conditional", to: "inertia_ssr_test/conditional#show"
        get "conditional_index", to: "inertia_ssr_test/conditional#index"
      end
    end
  end

  test "a page renders in the browser unless its controller turns SSR on" do
    InertiaRails::Configuration.any_instance.expects(:ssr_bundle).never
    @controller = PlainController.new
    get :show

    assert_response :ok
    assert_not_requested :post, SSR_URL
    assert_includes response.body, '<div id="app"></div>'
    assert_select "#site-header"
    assert_select "#site-footer"

    # inertia-loader.css shows this spinner while the root above is empty
    assert_select "#app:empty ~ .c-inertia-loader .c-loading-suspense"
  end

  test "inertia_ssr! renders on the server when its condition holds" do
    InertiaRails::Configuration.any_instance.stubs(:ssr_bundle).returns(nil)
    @controller = ConditionalController.new
    get :show, params: { ssr: "yes" }

    assert_requested :post, SSR_URL
    assert_includes response.body, SSR_BODY

    # The page arrives already rendered, so it has no spinner
    assert_select ".c-inertia-loader", count: 0
  end

  test "inertia_ssr! renders in the browser, without trying the SSR server, when DISABLE_INERTIA_SSR is set" do
    ENV["DISABLE_INERTIA_SSR"] = "true"
    InertiaRails::Configuration.any_instance.expects(:ssr_bundle).never
    @controller = ConditionalController.new
    get :show, params: { ssr: "yes" }

    assert_response :ok
    assert_not_requested :post, SSR_URL
    assert_includes response.body, '<div id="app"></div>'
  ensure
    ENV.delete("DISABLE_INERTIA_SSR")
  end

  test "inertia_ssr! leaves the page to the browser when its condition fails" do
    InertiaRails::Configuration.any_instance.expects(:ssr_bundle).never
    @controller = ConditionalController.new
    get :show, params: { ssr: "no" }

    assert_not_requested :post, SSR_URL
    assert_includes response.body, '<div id="app"></div>'
  end

  test "inertia_ssr! leaves actions outside only: to the browser" do
    InertiaRails::Configuration.any_instance.expects(:ssr_bundle).never
    @controller = ConditionalController.new
    get :index, params: { ssr: "yes" }

    assert_not_requested :post, SSR_URL
    assert_includes response.body, '<div id="app"></div>'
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

  private
  def stub_ssr(head: [])
    stub_request(:post, SSR_URL).to_return(
      body: { head:, body: '<div data-server-rendered="true" id="app">Rendered on the server</div>' }.to_json
    )
  end
end

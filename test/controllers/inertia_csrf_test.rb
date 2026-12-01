require "test_helper"

# Inertia sends the authenticity token as X-CSRF-Token, taken from the
# csrf-token meta tag and kept current by the csrf_token prop that every
# Inertia response shares. Forgery protection is off in the test environment,
# so these tests turn it on.
#
# They use a controller of their own, with routes local to the test. Drawing
# routes in an integration test would replace the app's routes, and Devise's
# with them.
class InertiaCsrfTest < ActionController::TestCase
  include Devise::Test::ControllerHelpers

  class TestController < ApplicationController
    def show = render_inertia("About/Show", meta_title: "Test")
    def create = head(:ok)

    # Devise does the same when someone signs in.
    def rotate = reset_csrf_token(request).then { head(:ok) }
  end

  tests TestController

  setup do
    @routes = ActionDispatch::Routing::RouteSet.new.tap do |routes|
      routes.draw do
        get "show", to: "inertia_csrf_test/test#show"
        post "create", to: "inertia_csrf_test/test#create"
        post "rotate", to: "inertia_csrf_test/test#rotate"
      end
    end

    @forgery_protection = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true

    user = create(:user)
    user.confirm
    sign_in user

    request.headers["X-Inertia"] = "true"
  end

  teardown do
    ActionController::Base.allow_forgery_protection = @forgery_protection
  end

  test "a request with the shared token passes forgery protection" do
    request.headers["X-CSRF-Token"] = current_token
    post :create

    assert_response :ok
  end

  test "a request without a token is refused" do
    current_token

    assert_raises ActionController::InvalidAuthenticityToken do
      post :create
    end
  end

  test "after the token changes, the next Inertia response carries one that works" do
    old_token = current_token
    request.headers["X-CSRF-Token"] = old_token
    post :rotate
    assert_response :ok

    assert_raises ActionController::InvalidAuthenticityToken do
      post :create
    end

    request.headers["X-CSRF-Token"] = current_token
    post :create
    assert_response :ok
  end

  private
  # Makes an Inertia visit, as the browser would, and returns the token it shares.
  def current_token
    get :show
    assert_response :ok

    response.parsed_body.dig("props", "csrfToken").tap { |token| assert token.present? }
  end
end

# inertia_rails would set an XSRF-TOKEN cookie on HTML responses, and a cookie
# stops Cloudflare caching a page.
class InertiaXsrfCookieTest < ActionDispatch::IntegrationTest
  setup do
    @forgery_protection = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
  end

  teardown do
    ActionController::Base.allow_forgery_protection = @forgery_protection
  end

  test "no page sets an XSRF-TOKEN cookie" do
    get about_path, headers: { "Accept" => "text/html" }
    assert_response :ok
    refute_includes response.headers["Set-Cookie"].to_s, "XSRF-TOKEN"

    get team_about_path, headers: { "Accept" => "text/html" }
    assert_response :ok
    refute_includes response.headers["Set-Cookie"].to_s, "XSRF-TOKEN"
  end
end

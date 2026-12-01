require "test_helper"

# Inertia sends the authenticity token as X-CSRF-Token, taken from the
# csrf-token meta tag and kept current by the csrf_token prop that every
# Inertia response shares. Forgery protection is off in the test environment,
# so these tests turn it on. They sign in, because the site only saves a
# session (and the token in it) once there is something else in it.
class InertiaCsrfTest < ActionDispatch::IntegrationTest
  class TestController < ApplicationController
    skip_before_action :authenticate_user!

    def show = render_inertia("About/Show", meta_title: "Test")
    def create = head(:ok)
    # Devise does the same when someone signs in.
    def rotate = reset_csrf_token(request).then { head(:ok) }
  end

  setup do
    @forgery_protection = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    sign_in!
  end

  teardown do
    ActionController::Base.allow_forgery_protection = @forgery_protection
  end

  test "no response sets an XSRF-TOKEN cookie" do
    get about_path, headers: { "Accept" => "text/html" }
    assert_response :ok
    refute_includes response.headers["Set-Cookie"].to_s, "XSRF-TOKEN"

    get team_about_path, headers: { "Accept" => "text/html" }
    assert_response :ok
    refute_includes response.headers["Set-Cookie"].to_s, "XSRF-TOKEN"
  end

  test "an Inertia request with the shared token passes forgery protection" do
    with_test_routes do
      post "/inertia_csrf_test", headers: inertia_headers.merge("X-CSRF-Token" => current_token)

      assert_response :ok
    end
  end

  test "an Inertia request without a token is refused" do
    with_test_routes do
      current_token

      assert_raises ActionController::InvalidAuthenticityToken do
        post "/inertia_csrf_test", headers: inertia_headers
      end
    end
  end

  test "after the session changes, the next Inertia response carries a token that works" do
    with_test_routes do
      old_token = current_token
      post "/inertia_csrf_test/rotate", headers: inertia_headers.merge("X-CSRF-Token" => old_token)
      assert_response :ok

      assert_raises ActionController::InvalidAuthenticityToken do
        post "/inertia_csrf_test", headers: inertia_headers.merge("X-CSRF-Token" => old_token)
      end

      post "/inertia_csrf_test", headers: inertia_headers.merge("X-CSRF-Token" => current_token)
      assert_response :ok
    end
  end

  private
  def with_test_routes(&)
    with_routing do |routes|
      routes.draw do
        get "inertia_csrf_test", to: "inertia_csrf_test/test#show"
        post "inertia_csrf_test", to: "inertia_csrf_test/test#create"
        post "inertia_csrf_test/rotate", to: "inertia_csrf_test/test#rotate"
      end

      yield
    end
  end

  def inertia_headers = { "X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version }

  # Makes an Inertia visit, as the browser would, and returns the token it shares.
  def current_token
    get "/inertia_csrf_test", headers: inertia_headers
    assert_response :ok

    response.parsed_body.dig("props", "csrfToken").tap { |token| assert token.present? }
  end
end

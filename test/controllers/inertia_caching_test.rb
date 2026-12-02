require "test_helper"

# Uses a controller of its own, with routes local to the test. Drawing routes
# in an integration test would replace the app's routes, and Devise's with them.
class InertiaCachingTest < ActionController::TestCase
  include Devise::Test::ControllerHelpers

  class TestController < ApplicationController
    skip_before_action :authenticate_user!

    def show
      expires_in 1.hour, public: true, "s-maxage": 1.day
      render_inertia "About/Show"
    end
  end

  tests TestController

  setup do
    @routes = ActionDispatch::Routing::RouteSet.new.tap do |routes|
      routes.draw { get "show", to: "inertia_caching_test/test#show" }
    end
  end

  test "an Inertia visit is never cached, even when the action asks to be" do
    request.headers["X-Inertia"] = "true"
    get :show

    assert_response :ok
    assert_equal "private, no-store", response.headers["Cache-Control"]
  end
end

class InertiaAboutCachingTest < ActionDispatch::IntegrationTest
  test "an Inertia visit to /about is never cached" do
    get about_path, headers: { "X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version }

    assert_response :ok
    assert_equal "private, no-store", response.headers["Cache-Control"]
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

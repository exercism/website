require "test_helper"

# Uses a controller of its own, with routes local to the test. Drawing routes
# in an integration test would replace the app's routes, and Devise's with them.
class InertiaCachingTest < ActionController::TestCase
  include Devise::Test::ControllerHelpers

  class Page < Inertia::Page
    component "About/Show"
    access :public
  end

  class TestController < ApplicationController
    skip_before_action :authenticate_user!

    def show
      expires_in 1.hour, public: true, "s-maxage": 1.day
      render inertia_page: Page.new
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

# inertia_rails would set an XSRF-TOKEN cookie, and with it a session cookie,
# on any response that Rails treats as HTML, from every controller that
# inherits from ActionController::Base. A cookie stops Cloudflare caching a
# response, so no response sets one. Forgery protection is off in the test
# environment, so these tests turn it on.
class InertiaXsrfCookieTest < ActionDispatch::IntegrationTest
  BROWSER_IMAGE_ACCEPT = "image/avif,image/webp,image/apng,image/svg+xml,image/*,*/*;q=0.8".freeze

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

  test "an avatar requested with a browser's image Accept header sets no cookie" do
    user = create :user

    get "/avatars/#{user.id}/#{user.version}", headers: { "Accept" => BROWSER_IMAGE_ACCEPT }

    assert_response :ok
    assert_nil response.headers["Set-Cookie"]
  end

  test "an avatar requested with no Accept header sets no cookie" do
    user = create :user

    get "/avatars/#{user.id}/#{user.version}"

    assert_response :ok
    assert_nil response.headers["Set-Cookie"]
  end

  test "an ActiveStorage attachment sets no cookie" do
    partner = create :partner
    partner.light_logo.attach(
      io: File.open(Rails.root.join("test", "fixtures", "test.jpg")),
      filename: "test.jpg",
      content_type: "image/jpeg"
    )

    get Rails.application.routes.url_helpers.url_for(partner.light_logo), headers: { "Accept" => BROWSER_IMAGE_ACCEPT }

    assert_response :ok
    assert_nil response.headers["Set-Cookie"]
  end
end

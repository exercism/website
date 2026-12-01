require "test_helper"

# inertia_rails sets an XSRF-TOKEN cookie on HTML responses whenever forgery
# protection is on, which it is everywhere but the test environment. A cookie
# on a public page would stop Cloudflare caching it, so InertiaConcern limits
# the cookie to pages rendered with Inertia.
class InertiaXsrfCookieTest < ActionDispatch::IntegrationTest
  setup do
    @forgery_protection = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
  end

  teardown do
    ActionController::Base.allow_forgery_protection = @forgery_protection
  end

  test "a page rendered without Inertia sets no XSRF-TOKEN cookie" do
    get team_about_path, headers: { "Accept" => "text/html" }

    assert_response :ok
    refute_includes response.headers["Set-Cookie"].to_s, "XSRF-TOKEN"
  end

  test "a page rendered with Inertia sets the XSRF-TOKEN cookie" do
    get about_path, headers: { "Accept" => "text/html" }

    assert_response :ok
    assert_includes response.headers["Set-Cookie"].to_s, "XSRF-TOKEN"
  end
end

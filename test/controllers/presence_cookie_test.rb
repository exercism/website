require "test_helper"

# The _exercism_user_id cookie tells caches and the forum's front-end that a
# visitor may be signed in. It must follow the session: set while there is
# one, deleted once there isn't, and never added to an anonymous response.
class PresenceCookieTest < ActionDispatch::IntegrationTest
  test "a signed-in request gets the cookie back if it was missing" do
    sign_in!

    get api_current_user_path, as: :json

    assert_response :ok
    assert_match(/\A_exercism_user_id=[^;]+; domain=\.?#{Regexp.escape(cookie_domain)}/i, presence_cookie_header)
  end

  test "an anonymous request without the cookie gets no Set-Cookie for it" do
    get api_ping_path, as: :json

    assert_nil presence_cookie_header
  end

  test "an anonymous request with the cookie has it deleted, on the domain it was set on" do
    set_domain = signed_in_cookie_domain
    start_new_session!
    cookies[:_exercism_user_id] = "stale"

    get api_ping_path, as: :json

    assert_deleted_on set_domain
  end

  test "an API 401 deletes the cookie" do
    set_domain = signed_in_cookie_domain
    start_new_session!
    cookies[:_exercism_user_id] = "stale"

    get api_forum_me_thread_states_path, as: :json

    assert_response :unauthorized
    assert_deleted_on set_domain
  end

  test "an HTML page that needs a user deletes the cookie as it sends them to log in" do
    set_domain = signed_in_cookie_domain
    start_new_session!
    cookies[:_exercism_user_id] = "stale"

    get settings_path

    assert_redirected_to new_user_session_path
    assert_deleted_on set_domain
  end

  test "logging out from fetch returns 204 and deletes the cookie" do
    ActionController::Base.allow_forgery_protection = true
    set_domain = signed_in_cookie_domain

    delete destroy_user_session_path, as: :json

    assert_response :no_content
    assert_deleted_on set_domain
    get api_current_user_path, as: :json
    assert_response :unauthorized
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  test "logging out from fetch when already signed out still returns 204" do
    cookies[:_exercism_user_id] = "stale"

    delete destroy_user_session_path, as: :json

    assert_response :no_content
    assert_deleted_on cookie_domain
  end

  test "logging out from a page still needs the authenticity token" do
    ActionController::Base.allow_forgery_protection = true
    sign_in!

    delete destroy_user_session_path

    assert_redirected_to new_user_session_path
    get api_current_user_path, as: :json
    assert_response :ok
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  test "logging out from a page still redirects" do
    sign_in!

    delete destroy_user_session_path

    assert_response :redirect
  end

  private
  # reset! also forgets the host set up for every integration test.
  def start_new_session!
    reset!
    host! URI(Rails.application.routes.default_url_options[:host]).host
  end

  def signed_in_cookie_domain
    sign_in!
    get api_current_user_path, as: :json
    presence_cookie_header[/domain=\.?([^;]+)/i, 1]
  end

  def assert_deleted_on(domain)
    header = presence_cookie_header
    assert header, "Expected a Set-Cookie header for _exercism_user_id"
    assert_match(/\A_exercism_user_id=;/, header)
    assert_match(/max-age=0|expires=Thu, 01 Jan 1970/i, header)
    assert_equal domain, header[/domain=\.?([^;]+)/i, 1]
  end

  def presence_cookie_header
    Array(response.headers["Set-Cookie"]).flat_map { |h| h.split("\n") }.find { |h| h.start_with?("_exercism_user_id=") }
  end

  def cookie_domain = URI(Rails.application.routes.default_url_options[:host]).host.split(".").last(2).join(".")
end

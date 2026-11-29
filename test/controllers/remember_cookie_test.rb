require "test_helper"

class RememberCookieTest < ActionDispatch::IntegrationTest
  test "an active user's remember-me cookie is set again once a day" do
    sign_in!
    # Devise's test sign-in sends no session cookie on the first request.
    get api_current_user_path, as: :json
    get api_current_user_path, as: :json
    assert remember_cookie_header, "Expected a request with a session to set the remember-me cookie"

    get api_current_user_path, as: :json
    assert_nil remember_cookie_header

    travel 1.day do
      get api_current_user_path, as: :json
      assert remember_cookie_header
    end
  end

  test "a bearer-token request gets no remember-me cookie" do
    user = create :user
    token = create :user_auth_token, user: user

    get api_validate_token_path, headers: { "Authorization" => "Bearer #{token.token}" }, as: :json

    assert_nil remember_cookie_header
  end

  private
  def remember_cookie_header
    Array(response.headers["Set-Cookie"]).flat_map { |h| h.split("\n") }.find { |h| h.start_with?("remember_user_token=") }
  end
end

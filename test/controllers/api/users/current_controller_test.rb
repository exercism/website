require "test_helper"

class API::Users::CurrentControllerTest < ActionDispatch::IntegrationTest
  test "returns 401 without a session, and is never cached" do
    get api_current_user_path, as: :json

    assert_response :unauthorized
    assert_equal "private, no-store", response.headers["Cache-Control"]
  end

  test "ignores bearer tokens" do
    token = create :user_auth_token

    get api_current_user_path, headers: { "Authorization" => "Bearer #{token.token}" }, as: :json

    assert_response :unauthorized
  end

  test "returns the signed-in user" do
    user = create :user, handle: "alice", name: "Alice", roles: [:maintainer], reputation: 1234
    sign_in!(user)

    get api_current_user_path, as: :json

    assert_response :ok
    assert_equal "private, no-store", response.headers["Cache-Control"]
    expected = {
      handle: "alice",
      name: "Alice",
      avatar_url: user.avatar_url,
      flair: nil,
      reputation: 1234,
      formatted_reputation: "1,234",
      locale: nil,
      theme: "light",
      insiders_status: user.insiders_status.to_s,
      is_insider: false,
      onboarded: true,
      roles: {
        is_admin: false,
        is_maintainer_admin: false,
        is_maintainer: true,
        is_moderator: false,
        is_staff: false,
        is_mentor: true,
        is_forum_staff: false
      },
      links: { profile: nil, onboarding: nil }
    }
    assert_equal expected.as_json, response.parsed_body["user"]
  end

  test "returns the user's saved locale" do
    user = create :user
    user.data.update!(locale: "hu")
    sign_in!(user)

    get api_current_user_path, as: :json

    assert_equal "hu", response.parsed_body["user"]["locale"]
  end

  test "returns the user's saved theme" do
    user = create :user
    user.preferences.update!(theme: "dark")
    sign_in!(user)

    get api_current_user_path, as: :json

    assert_equal "dark", response.parsed_body["user"]["theme"]
  end

  test "returns a user who has not onboarded" do
    user = create :user
    sign_in!(user)
    user.data.update!(accepted_terms_at: nil, accepted_privacy_policy_at: nil)

    get api_current_user_path, as: :json

    assert_response :ok
    refute response.parsed_body["user"]["onboarded"]
    assert_equal Exercism::Routes.user_onboarding_url, response.parsed_body["user"]["links"]["onboarding"]
  end
end

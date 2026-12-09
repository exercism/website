require_relative './base_test_case'

class API::UnsubscribeControllerTest < API::BaseTestCase
  test "create turns off the preference without a session" do
    user = create :user
    token = user.communication_preferences.token

    post api_unsubscribe_url(token:, key: :email_on_acquired_badge_notification),
      params: "List-Unsubscribe=One-Click",
      headers: { "Content-Type" => "application/x-www-form-urlencoded" }

    assert_response :ok
    refute user.communication_preferences.reload.email_on_acquired_badge_notification
  end

  test "create returns 404 for an unknown token" do
    post api_unsubscribe_url(token: "unknown", key: :email_on_acquired_badge_notification)

    assert_response :not_found
  end

  test "create returns 404 without a token" do
    create :user

    post api_unsubscribe_url(key: :email_on_acquired_badge_notification)

    assert_response :not_found
  end

  test "create returns 404 for an invalid key" do
    user = create :user

    post api_unsubscribe_url(token: user.communication_preferences.token, key: :token)

    assert_response :not_found
  end
end

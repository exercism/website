require_relative '../base_test_case'

class API::Settings::UserPreferencesControllerTest < API::BaseTestCase
  ###
  # UPDATE
  ###
  test "update is rate limited" do
    setup_user

    beginning_of_minute = Time.current.beginning_of_minute
    travel_to beginning_of_minute

    user_preferences = {
      auto_update_exercises: false,
      allow_comments_by_default: false
    }

    20.times do
      patch api_settings_user_preferences_path(user_preferences:), headers: @headers, as: :json
      assert_response :ok
    end

    patch api_settings_user_preferences_path(user_preferences:), headers: @headers, as: :json
    assert_response :too_many_requests

    # Verify that the rate limit resets every minute
    travel_to beginning_of_minute + 1.minute

    patch api_settings_user_preferences_path(user_preferences:), headers: @headers, as: :json
    assert_response :ok
  end

  test "update sets the dark theme for a non-insider" do
    setup_user
    refute @current_user.insider?

    patch api_settings_user_preferences_path(user_preferences: { theme: "dark" }), headers: @headers, as: :json

    assert_response :ok
    assert_equal "dark", @current_user.preferences.reload.theme
  end

  test "update sets the matrix theme" do
    setup_user

    patch api_settings_user_preferences_path(user_preferences: { theme: "matrix" }), headers: @headers, as: :json

    assert_response :ok
    assert_equal "matrix", @current_user.preferences.reload.theme
  end

  test "update sets the pink theme" do
    setup_user

    patch api_settings_user_preferences_path(user_preferences: { theme: "pink" }), headers: @headers, as: :json

    assert_response :ok
    assert_equal "pink", @current_user.preferences.reload.theme
  end

  test "update sets the paper theme" do
    setup_user

    patch api_settings_user_preferences_path(user_preferences: { theme: "paper" }), headers: @headers, as: :json

    assert_response :ok
    assert_equal "paper", @current_user.preferences.reload.theme
  end

  test "update sets the amber theme" do
    setup_user

    patch api_settings_user_preferences_path(user_preferences: { theme: "amber" }), headers: @headers, as: :json

    assert_response :ok
    assert_equal "amber", @current_user.preferences.reload.theme
  end

  test "update sets the synthwave theme" do
    setup_user

    patch api_settings_user_preferences_path(user_preferences: { theme: "synthwave" }), headers: @headers, as: :json

    assert_response :ok
    assert_equal "synthwave", @current_user.preferences.reload.theme
  end
end

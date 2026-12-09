require "test_helper"

class User::UpdateCommunicationPreferenceTest < ActiveSupport::TestCase
  test "turns off the given preference" do
    user = create :user

    User::UpdateCommunicationPreference.(user, "email_on_acquired_badge_notification", false)

    refute user.communication_preferences.reload.email_on_acquired_badge_notification
    assert user.communication_preferences.email_on_acquired_trophy_notification
  end

  test "turns on the given preference" do
    user = create :user
    user.communication_preferences.update!(email_on_acquired_badge_notification: false, email_on_acquired_trophy_notification: false)

    User::UpdateCommunicationPreference.(user, "email_on_acquired_badge_notification", true)

    assert user.communication_preferences.reload.email_on_acquired_badge_notification
    refute user.communication_preferences.email_on_acquired_trophy_notification
  end

  test "raises for a key that is not a preference" do
    user = create :user

    assert_raises InvalidCommunicationPreferenceKeyError do
      User::UpdateCommunicationPreference.(user, "token", false)
    end

    assert_raises InvalidCommunicationPreferenceKeyError do
      User::UpdateCommunicationPreference.(user, nil, false)
    end
  end
end

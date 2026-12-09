require "test_helper"

class User::UnsubscribeFromEmailTest < ActiveSupport::TestCase
  test "turns off the given preference" do
    user = create :user

    User::UnsubscribeFromEmail.(user, "email_on_acquired_badge_notification")

    refute user.communication_preferences.reload.email_on_acquired_badge_notification
    assert user.communication_preferences.email_on_acquired_trophy_notification
  end

  test "raises for a key that is not a preference" do
    user = create :user

    assert_raises InvalidCommunicationPreferenceKeyError do
      User::UnsubscribeFromEmail.(user, "token")
    end

    assert_raises InvalidCommunicationPreferenceKeyError do
      User::UnsubscribeFromEmail.(user, nil)
    end
  end
end

require 'test_helper'

class SerializeCommunicationPreferencesTest < ActiveSupport::TestCase
  test "groups the preferences by who receives them" do
    preferences = create(:user).communication_preferences
    preferences.update!(email_on_acquired_trophy_notification: false)

    serialized = SerializeCommunicationPreferences.(preferences)

    assert_equal %i[mentor student achievements misc], serialized.keys
    assert_equal [
      {
        key: :email_on_acquired_badge_notification,
        value: true,
        label: "I unlock a new badge"
      },
      {
        key: :email_on_acquired_trophy_notification,
        value: false,
        label: "I unlock a new trophy"
      }
    ], serialized[:achievements]
    assert_includes serialized[:mentor].pluck(:key), :email_on_student_replied_to_discussion_notification
    assert_includes serialized[:student].pluck(:key), :email_on_mentor_replied_to_discussion_notification
  end

  test "shows one preference for onboarding hints" do
    keys = SerializeCommunicationPreferences.(create(:user).communication_preferences).values.flatten.pluck(:key)

    assert_includes keys, :receive_onboarding_emails
    refute_includes keys, :email_on_nudge_notification
  end
end

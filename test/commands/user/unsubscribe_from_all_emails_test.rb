require "test_helper"

class User::UnsubscribeFromAllEmailsTest < ActiveSupport::TestCase
  test "turns off every email, the forum's included" do
    user = create :user
    preferences = user.communication_preferences
    preferences.update!(User::CommunicationPreferences.keys.index_with(true))

    User::UnsubscribeFromAllEmails.(user)

    preferences.reload
    assert(User::CommunicationPreferences.keys.none? { |key| preferences.public_send(key) })
    refute preferences.email_on_forum_mention_notification
  end
end

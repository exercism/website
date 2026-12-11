require "test_helper"

class SerializeCommunicationPreferencesTest < ActiveSupport::TestCase
  test "includes the forum's emails" do
    preferences = create(:user).communication_preferences

    keys = SerializeCommunicationPreferences.(preferences)[:forum].map { |p| p[:key] }

    assert_equal User::CommunicationPreferences.forum_keys, keys
  end

  test "before the forum opens, only admins see its emails" do
    close_forum!

    assert_empty SerializeCommunicationPreferences.(create(:user).communication_preferences)[:forum]
    refute_empty SerializeCommunicationPreferences.(create(:user, :admin).communication_preferences)[:forum]
  end
end

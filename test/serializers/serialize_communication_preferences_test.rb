require "test_helper"

class SerializeCommunicationPreferencesTest < ActiveSupport::TestCase
  test "includes the forum's emails" do
    keys = SerializeCommunicationPreferences.(create(:user))[:forum].map { |p| p[:key] }

    assert_equal User::CommunicationPreferences.forum_keys, keys
  end

  test "before the forum opens, only admins see its emails" do
    close_forum!

    assert_empty SerializeCommunicationPreferences.(create(:user))[:forum]
    refute_empty SerializeCommunicationPreferences.(create(:user, :admin))[:forum]
  end
end

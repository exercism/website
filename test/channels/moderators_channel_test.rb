require "test_helper"

class ModeratorsChannelTest < ActionCable::Channel::TestCase
  test "moderators and admins can subscribe" do
    [create(:user, roles: [:moderator]), create(:user, :admin)].each do |user|
      stub_connection current_user: user

      subscribe

      assert subscription.confirmed?
      assert_has_stream ModeratorsChannel::STREAM
    end
  end

  test "everyone else is rejected" do
    [nil, create(:user), create(:user, :staff), create(:user, :maintainer_admin)].each do |user|
      stub_connection current_user: user

      subscribe

      assert subscription.rejected?
    end
  end

  test ".broadcast_changed! tells every subscriber that something changed" do
    assert_broadcast_on(ModeratorsChannel::STREAM, type: "moderation.changed") do
      ModeratorsChannel.broadcast_changed!
    end
  end
end

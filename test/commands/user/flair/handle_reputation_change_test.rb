require "test_helper"

class User::Flair::HandleReputationChangeTest < ActiveSupport::TestCase
  test "queues a flair update for all-time maintaining and building rows" do
    user = create :user
    maintaining = create(:user_reputation_period, user:, category: :maintaining)
    building = create(:user_reputation_period, user:, category: :building)

    User::UpdateFlair.expects(:defer).with(user).twice

    User::Flair::HandleReputationChange.(maintaining)
    User::Flair::HandleReputationChange.(building)
  end

  test "queues nothing for other rows" do
    user = create :user
    track = create :track
    User::UpdateFlair.expects(:defer).never

    [
      create(:user_reputation_period, user:, category: :any),
      create(:user_reputation_period, user:, category: :authoring),
      create(:user_reputation_period, user:, period: :year, category: :maintaining),
      create(:user_reputation_period, user:, about: :track, track_id: track.id, category: :building)
    ].each { |period| User::Flair::HandleReputationChange.(period) }
  end
end

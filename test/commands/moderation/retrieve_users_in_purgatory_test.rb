require "test_helper"

class Moderation::RetrieveUsersInPurgatoryTest < ActiveSupport::TestCase
  test "lists only users in purgatory, longest-waiting first" do
    actor = create :user
    newer = create :user, moderation_status: :purgatory
    older = create :user, moderation_status: :purgatory
    create :user, moderation_status: :approved
    ModerationAction.create!(actor:, user: newer, action: "purgatory", created_at: 1.day.ago)
    ModerationAction.create!(actor:, user: older, action: "purgatory", created_at: 5.days.ago)

    assert_equal [older, newer], Moderation::RetrieveUsersInPurgatory.()
  end
end

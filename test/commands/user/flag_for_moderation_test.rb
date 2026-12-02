require "test_helper"

class User::FlagForModerationTest < ActiveSupport::TestCase
  test "moves a user from none to purgatory as the system user" do
    system_user = create :user, :system
    user = create :user

    User::FlagForModeration.(user, reason: "Spam links")

    assert user.reload.in_purgatory?
    action = ModerationAction.last
    assert_equal [system_user, "purgatory", "Spam links"], [action.actor, action.action, action.reason]
  end

  test "leaves users who are not in none alone" do
    create :user, :system
    users = %i[purgatory approved disabled].map { |status| create :user, moderation_status: status }

    users.each { |user| User::FlagForModeration.(user, reason: "Again") }

    statuses = users.map { |u| u.reload.moderation_status }
    assert_equal %w[purgatory approved disabled], statuses
    assert_equal 0, ModerationAction.count
  end
end

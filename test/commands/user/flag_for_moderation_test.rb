require "test_helper"

class User::FlagForModerationTest < ActiveSupport::TestCase
  test "moves a user from none to pending as the system user" do
    system_user = create :user, :system
    user = create :user

    User::FlagForModeration.(user, reason: "Spam links")

    assert user.reload.moderation_pending?
    assert user.shadow_banned?
    action = ModerationAction.last
    assert_equal [system_user, "pending", "Spam links"], [action.actor, action.action, action.reason]
  end

  test "never lowers a stricter status" do
    create :user, :system
    banned = create :user, moderation_status: :shadow_banned
    disabled = create :user, moderation_status: :disabled
    pending = create :user, moderation_status: :pending

    [banned, disabled, pending].each { |user| User::FlagForModeration.(user, reason: "Again") }

    statuses = [banned, disabled, pending].map { |user| user.reload.moderation_status }
    assert_equal %w[shadow_banned disabled pending], statuses
    assert_equal 0, ModerationAction.count
  end
end

require "test_helper"

class User::SetModerationStatusTest < ActiveSupport::TestCase
  test "disables a user and records the action with its reason" do
    freeze_time do
      user = create :user
      actor = create :user

      User::SetModerationStatus.(user, :disabled, actor, reason: "Card testing")

      user.reload
      assert user.disabled?
      assert_equal Time.current, user.disabled_at
      action = ModerationAction.last
      assert_equal [actor, user, "disabled", "Card testing"], [action.actor, action.user, action.action, action.reason]
    end
  end

  test "shadow bans a user and keeps the old columns in step" do
    freeze_time do
      user = create :user
      actor = create :user

      User::SetModerationStatus.(user, :shadow_banned, actor)

      user.reload
      assert user.moderation_shadow_banned?
      assert_equal Time.current, user.shadow_banned_at
      assert_equal actor.id, user.shadow_banned_by_id
      assert_nil user.disabled_at
      assert_nil ModerationAction.last.reason
    end
  end

  test "clears the old columns when the status goes back to none" do
    user = create :user, moderation_status: :disabled, disabled_at: Time.current

    User::SetModerationStatus.(user, :none, create(:user))

    user.reload
    assert user.moderation_none?
    assert_nil user.disabled_at
    assert_nil user.shadow_banned_at
    assert_equal "none", ModerationAction.last.action
  end

  test "disabling a shadow banned user replaces the ban" do
    user = create :user, moderation_status: :shadow_banned, shadow_banned_at: Time.current

    User::SetModerationStatus.(user, :disabled, create(:user))

    user.reload
    assert user.moderation_disabled?
    assert_nil user.shadow_banned_at
  end

  test "writes nothing when the status is unchanged" do
    user = create :user, moderation_status: :disabled

    User::SetModerationStatus.(user, :disabled, create(:user))

    assert_equal 0, ModerationAction.count
  end

  test "refuses iHiD, the system user and the actor" do
    actor = create :user
    ihid = create :user, id: User::IHID_USER_ID
    system_user = create :user, :system

    [ihid, system_user, actor].each do |user|
      assert_raises(User::CannotBeRestrictedError) { User::SetModerationStatus.(user, :pending, actor) }
      assert_raises(User::CannotBeRestrictedError) { User::SetModerationStatus.(user, :disabled, actor) }
    end
    assert_equal 0, ModerationAction.count
    assert ihid.reload.moderation_none?
  end

  test "rejects an unknown status" do
    assert_raises(ArgumentError) { User::SetModerationStatus.(create(:user), :banned, create(:user)) }
  end
end

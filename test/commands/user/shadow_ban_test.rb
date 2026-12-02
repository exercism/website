require "test_helper"

class User::ShadowBanTest < ActiveSupport::TestCase
  test "shadow bans the user and records the action" do
    freeze_time do
      user = create :user
      actor = create :user

      User::ShadowBan.(user, actor)

      assert_equal Time.current, user.reload.shadow_banned_at
      assert_equal actor.id, user.shadow_banned_by_id
      action = ModerationAction.last
      assert_equal [actor, user, "shadow_ban"], [action.actor, action.user, action.action]
    end
  end

  test "records nothing if the user is already shadow banned" do
    user = create :user, shadow_banned_at: Time.current

    User::ShadowBan.(user, create(:user))

    assert_equal 0, ModerationAction.count
  end

  test "keeps an existing disable" do
    user = create :user, disabled_at: Time.current

    User::ShadowBan.(user, create(:user))

    assert user.reload.shadow_banned?
    assert user.disabled?
  end

  test "refuses iHiD, the system user and yourself" do
    ihid = create :user, id: User::IHID_USER_ID
    system_user = create :user, :system
    actor = create :user

    assert_raises(User::CannotBeRestrictedError) { User::ShadowBan.(ihid, actor) }
    assert_raises(User::CannotBeRestrictedError) { User::ShadowBan.(system_user, actor) }
    assert_raises(User::CannotBeRestrictedError) { User::ShadowBan.(actor, actor) }
    refute ihid.reload.shadow_banned?
    assert_equal 0, ModerationAction.count
  end
end

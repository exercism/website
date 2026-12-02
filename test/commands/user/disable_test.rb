require "test_helper"

class User::DisableTest < ActiveSupport::TestCase
  test "sets disabled_at and records the action" do
    freeze_time do
      user = create :user
      actor = create :user

      User::Disable.(user, actor)

      assert_equal Time.current, user.reload.disabled_at
      action = ModerationAction.last
      assert_equal [actor, user, "disable"], [action.actor, action.user, action.action]
    end
  end

  test "keeps the original time and records nothing if the user is already disabled" do
    disabled_at = Time.current - 3.days
    user = create :user, disabled_at: disabled_at

    User::Disable.(user, create(:user))

    assert_equal disabled_at.to_i, user.reload.disabled_at.to_i
    assert_equal 0, ModerationAction.count
  end

  test "keeps an existing shadow ban" do
    user = create :user, shadow_banned_at: Time.current

    User::Disable.(user, create(:user))

    assert user.reload.disabled?
    assert user.shadow_banned?
  end

  test "refuses iHiD" do
    ihid = create :user, id: User::IHID_USER_ID

    assert_raises(User::CannotBeRestrictedError) { User::Disable.(ihid, create(:user)) }
    refute ihid.reload.disabled?
    assert_equal 0, ModerationAction.count
  end

  test "refuses the system user" do
    system_user = create :user, :system

    assert_raises(User::CannotBeRestrictedError) { User::Disable.(system_user, create(:user)) }
    refute system_user.reload.disabled?
  end

  test "refuses disabling yourself" do
    user = create :user

    assert_raises(User::CannotBeRestrictedError) { User::Disable.(user, user) }
    refute user.reload.disabled?
  end
end

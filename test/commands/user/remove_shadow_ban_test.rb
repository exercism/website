require "test_helper"

class User::RemoveShadowBanTest < ActiveSupport::TestCase
  test "clears the shadow ban and records the action" do
    actor = create :user
    user = create :user, shadow_banned_at: Time.current, shadow_banned_by_id: actor.id

    User::RemoveShadowBan.(user, actor)

    refute user.reload.shadow_banned?
    assert_nil user.shadow_banned_by_id
    action = ModerationAction.last
    assert_equal [actor, user, "unshadow_ban"], [action.actor, action.user, action.action]
  end

  test "records nothing if the user is not shadow banned" do
    User::RemoveShadowBan.(create(:user), create(:user))

    assert_equal 0, ModerationAction.count
  end

  test "keeps a disable" do
    user = create :user, disabled_at: Time.current, shadow_banned_at: Time.current

    User::RemoveShadowBan.(user, create(:user))

    assert user.reload.disabled?
  end
end

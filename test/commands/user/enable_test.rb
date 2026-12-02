require "test_helper"

class User::EnableTest < ActiveSupport::TestCase
  test "clears disabled_at and records the action" do
    user = create :user, disabled_at: Time.current
    actor = create :user

    User::Enable.(user, actor)

    refute user.reload.disabled?
    action = ModerationAction.last
    assert_equal [actor, user, "enable"], [action.actor, action.user, action.action]
  end

  test "records nothing if the user is not disabled" do
    User::Enable.(create(:user), create(:user))

    assert_equal 0, ModerationAction.count
  end

  test "keeps a shadow ban" do
    user = create :user, disabled_at: Time.current, shadow_banned_at: Time.current

    User::Enable.(user, create(:user))

    refute user.reload.disabled?
    assert user.shadow_banned?
  end
end

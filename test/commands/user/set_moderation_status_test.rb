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

  test "the system user puts a user in purgatory and the old columns follow" do
    freeze_time do
      user = create :user
      system_user = create :user, :system

      User::SetModerationStatus.(user, :purgatory, system_user, reason: "Spam")

      user.reload
      assert user.in_purgatory?
      assert_equal Time.current, user.shadow_banned_at
      assert_equal system_user.id, user.shadow_banned_by_id
      assert_nil user.disabled_at
    end
  end

  test "moderators cannot put a user in purgatory" do
    user = create :user

    assert_raises(User::CannotBeRestrictedError) { User::SetModerationStatus.(user, :purgatory, create(:user, roles: [:moderator])) }

    assert user.reload.moderation_none?
    assert_equal 0, ModerationAction.count
  end

  test "purgatory never applies to approved or disabled users" do
    system_user = create :user, :system
    approved = create :user, moderation_status: :approved
    disabled = create :user, moderation_status: :disabled

    [approved, disabled].each { |user| User::SetModerationStatus.(user, :purgatory, system_user) }

    assert approved.reload.moderation_approved?
    assert disabled.reload.disabled?
    assert_equal 0, ModerationAction.count
  end

  test "approves a user" do
    user = create :user, moderation_status: :purgatory

    User::SetModerationStatus.(user, :approved, create(:user), reason: "Known person")

    assert user.reload.moderation_approved?
    assert_nil user.shadow_banned_at
    assert_equal "approved", ModerationAction.last.action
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

  test "writes nothing when the status is unchanged" do
    user = create :user, moderation_status: :disabled

    User::SetModerationStatus.(user, :disabled, create(:user))

    assert_equal 0, ModerationAction.count
  end

  test "refuses to disable or put in purgatory iHiD, the system user and the actor" do
    actor = create :user
    ihid = create :user, id: User::IHID_USER_ID
    system_user = create :user, :system

    [ihid, system_user, actor].each do |user|
      assert_raises(User::CannotBeRestrictedError) { User::SetModerationStatus.(user, :disabled, actor) }
    end
    assert_raises(User::CannotBeRestrictedError) { User::SetModerationStatus.(ihid, :purgatory, system_user) }
    assert_equal 0, ModerationAction.count
    assert ihid.reload.moderation_none?
  end

  test "rejects an unknown status" do
    assert_raises(ArgumentError) { User::SetModerationStatus.(create(:user), :banned, create(:user)) }
  end
end

require "test_helper"

class User::RetrieveRestrictedUsersTest < ActiveSupport::TestCase
  test "lists users with a status, pending first and then by latest action" do
    actor = create :user
    older = create :user, moderation_status: :disabled
    newer = create :user, moderation_status: :shadow_banned
    pending = create :user, moderation_status: :pending
    create :user
    ModerationAction.create!(actor:, user: older, action: "disabled", created_at: 3.days.ago)
    ModerationAction.create!(actor:, user: newer, action: "shadow_banned", created_at: 1.day.ago)
    ModerationAction.create!(actor:, user: pending, action: "pending", created_at: 5.days.ago)

    assert_equal [pending, newer, older], User::RetrieveRestrictedUsers.()
  end

  test "exposes the latest action date, which is empty without actions" do
    user = create :user, moderation_status: :disabled
    other = create :user, moderation_status: :disabled
    freeze_time do
      ModerationAction.create!(actor: create(:user), user:, action: "disabled")

      result = User::RetrieveRestrictedUsers.().index_by(&:id)

      assert_equal Time.current.to_i, result[user.id][:latest_action_at].to_i
      assert_nil result[other.id][:latest_action_at]
    end
  end

  test "sorts by status from pending to disabled" do
    disabled = create :user, handle: "aaa", moderation_status: :disabled
    banned = create :user, handle: "bbb", moderation_status: :shadow_banned
    pending = create :user, handle: "ccc", moderation_status: :pending

    assert_equal [pending, banned, disabled], User::RetrieveRestrictedUsers.(sort: "status")
    assert_equal [disabled, banned, pending], User::RetrieveRestrictedUsers.(sort: "status", dir: "desc")
  end

  test "sorts by handle" do
    b = create :user, handle: "bbb", moderation_status: :disabled
    a = create :user, handle: "aaa", moderation_status: :pending

    assert_equal [a, b], User::RetrieveRestrictedUsers.(sort: "handle")
    assert_equal [b, a], User::RetrieveRestrictedUsers.(sort: "handle", dir: "desc")
  end

  test "paginates" do
    create_list :user, 3, moderation_status: :disabled

    assert_equal 2, User::RetrieveRestrictedUsers.(page: 1, per: 2).size
    assert_equal 1, User::RetrieveRestrictedUsers.(page: 2, per: 2).size
    assert_equal 3, User::RetrieveRestrictedUsers.(page: 1, per: 2).total_count
  end
end

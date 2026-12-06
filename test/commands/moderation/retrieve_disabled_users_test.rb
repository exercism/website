require "test_helper"

class Moderation::RetrieveDisabledUsersTest < ActiveSupport::TestCase
  test "lists only disabled users, with the latest action first" do
    actor = create :user
    older = create :user, moderation_status: :disabled
    newer = create :user, moderation_status: :disabled
    create :user, moderation_status: :approved
    create :user, moderation_status: :purgatory
    create :user
    ModerationAction.create!(actor:, user: older, action: "disabled", created_at: 3.days.ago)
    ModerationAction.create!(actor:, user: newer, action: "disabled", created_at: 1.day.ago)

    assert_equal [newer, older], Moderation::RetrieveDisabledUsers.()
  end

  test "exposes the latest action date, which is empty without actions" do
    user = create :user, moderation_status: :disabled
    other = create :user, moderation_status: :disabled
    freeze_time do
      ModerationAction.create!(actor: create(:user), user:, action: "disabled")

      result = Moderation::RetrieveDisabledUsers.().index_by(&:id)

      assert_equal Time.current.to_i, result[user.id][:latest_action_at].to_i
      assert_nil result[other.id][:latest_action_at]
    end
  end

  test "sorts by date" do
    actor = create :user
    older = create :user, moderation_status: :disabled
    newer = create :user, moderation_status: :disabled
    ModerationAction.create!(actor:, user: older, action: "disabled", created_at: 3.days.ago)
    ModerationAction.create!(actor:, user: newer, action: "disabled", created_at: 1.day.ago)

    assert_equal [older, newer], Moderation::RetrieveDisabledUsers.(sort: "date")
    assert_equal [newer, older], Moderation::RetrieveDisabledUsers.(sort: "date", dir: "desc")
  end

  test "sorts by handle" do
    b = create :user, handle: "bbb", moderation_status: :disabled
    a = create :user, handle: "aaa", moderation_status: :disabled

    assert_equal [a, b], Moderation::RetrieveDisabledUsers.(sort: "handle")
    assert_equal [b, a], Moderation::RetrieveDisabledUsers.(sort: "handle", dir: "desc")
  end

  test "paginates" do
    create_list :user, 3, moderation_status: :disabled

    assert_equal 2, Moderation::RetrieveDisabledUsers.(page: 1, per: 2).size
    assert_equal 1, Moderation::RetrieveDisabledUsers.(page: 2, per: 2).size
    assert_equal 3, Moderation::RetrieveDisabledUsers.(page: 1, per: 2).total_count
  end
end

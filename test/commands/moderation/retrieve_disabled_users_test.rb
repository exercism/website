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

  test "searches handles and names, ignoring case" do
    by_handle = create :user, handle: "spam-king", name: "Alan", moderation_status: :disabled
    by_name = create :user, handle: "beth", name: "Queen of Spam", moderation_status: :disabled
    create :user, handle: "carl", name: "Carl", moderation_status: :disabled
    create :user, handle: "spam-free", name: "Dora"

    assert_equal [by_name, by_handle], Moderation::RetrieveDisabledUsers.(criteria: "SPAM", sort: "handle")
  end

  test "searches for every word, in the handle or the name" do
    user = create :user, handle: "alan-99", name: "Alan Jones", moderation_status: :disabled
    create :user, handle: "alan-12", name: "Alan Smith", moderation_status: :disabled

    assert_equal [user], Moderation::RetrieveDisabledUsers.(criteria: " jones  99 ")
  end

  test "searches for wildcard characters as they are typed" do
    user = create :user, name: "a_b", moderation_status: :disabled
    create :user, name: "a-b", moderation_status: :disabled

    assert_equal [user], Moderation::RetrieveDisabledUsers.(criteria: "a_b")
    assert_empty Moderation::RetrieveDisabledUsers.(criteria: "%")
  end

  test "lists everyone for a blank search" do
    user = create :user, moderation_status: :disabled

    assert_equal [user], Moderation::RetrieveDisabledUsers.(criteria: " ")
  end

  test "paginates a search" do
    3.times { |i| create :user, handle: "spam-#{i}", moderation_status: :disabled }
    create :user, handle: "other", name: "Other", moderation_status: :disabled

    users = Moderation::RetrieveDisabledUsers.(criteria: "spam", sort: "handle", page: 2, per: 2)
    assert_equal %w[spam-2], users.map(&:handle)
    assert_equal 3, users.total_count
  end

  test "paginates" do
    create_list :user, 3, moderation_status: :disabled

    assert_equal 2, Moderation::RetrieveDisabledUsers.(page: 1, per: 2).size
    assert_equal 1, Moderation::RetrieveDisabledUsers.(page: 2, per: 2).size
    assert_equal 3, Moderation::RetrieveDisabledUsers.(page: 1, per: 2).total_count
  end
end

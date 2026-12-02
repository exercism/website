require "test_helper"

class User::RetrieveRestrictedUsersTest < ActiveSupport::TestCase
  test "lists disabled and shadow banned users, newest first, once each" do
    older = create :user, disabled_at: 3.days.ago
    both = create :user, disabled_at: 2.days.ago, shadow_banned_at: 1.day.ago
    newer = create :user, shadow_banned_at: 12.hours.ago
    create :user

    assert_equal [newer, both, older], User::RetrieveRestrictedUsers.()
  end

  test "paginates" do
    create_list :user, 3, disabled_at: Time.current

    assert_equal 2, User::RetrieveRestrictedUsers.(page: 1, per: 2).size
    assert_equal 1, User::RetrieveRestrictedUsers.(page: 2, per: 2).size
  end
end

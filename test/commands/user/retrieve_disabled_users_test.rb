require "test_helper"

class User::RetrieveDisabledUsersTest < ActiveSupport::TestCase
  test "lists disabled users, newest first" do
    older = create :user, disabled_at: 2.days.ago
    newer = create :user, disabled_at: 1.day.ago
    create :user

    assert_equal [newer, older], User::RetrieveDisabledUsers.()
  end

  test "paginates" do
    create_list :user, 3, disabled_at: Time.current

    assert_equal 2, User::RetrieveDisabledUsers.(page: 1, per: 2).size
    assert_equal 1, User::RetrieveDisabledUsers.(page: 2, per: 2).size
  end
end

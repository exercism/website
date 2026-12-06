require "test_helper"

class Moderation::EnsureRestrictableTest < ActiveSupport::TestCase
  test "allows restricting another user" do
    Moderation::EnsureRestrictable.(create(:user), create(:user))
  end

  test "refuses iHiD" do
    ihid = create :user, id: User::IHID_USER_ID

    assert_raises(User::CannotBeRestrictedError) { Moderation::EnsureRestrictable.(ihid, create(:user)) }
  end

  test "refuses the system user" do
    system_user = create :user, :system

    assert_raises(User::CannotBeRestrictedError) { Moderation::EnsureRestrictable.(system_user, create(:user)) }
  end

  test "refuses restricting yourself" do
    user = create :user

    assert_raises(User::CannotBeRestrictedError) { Moderation::EnsureRestrictable.(user, user) }
  end
end

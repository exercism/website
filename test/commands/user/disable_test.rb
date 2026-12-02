require "test_helper"

class User::DisableTest < ActiveSupport::TestCase
  test "sets disabled_at" do
    freeze_time do
      user = create :user

      User::Disable.(user)

      assert_equal Time.current, user.reload.disabled_at
    end
  end

  test "keeps the original time if the user is already disabled" do
    disabled_at = Time.current - 3.days
    user = create :user, disabled_at: disabled_at

    User::Disable.(user)

    assert_equal disabled_at.to_i, user.reload.disabled_at.to_i
  end
end

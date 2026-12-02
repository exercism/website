require "test_helper"

class User::EnableTest < ActiveSupport::TestCase
  test "clears disabled_at" do
    user = create :user, disabled_at: Time.current

    User::Enable.(user)

    refute user.reload.disabled?
  end
end

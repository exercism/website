require "test_helper"

class Forum::SerializeViewerTest < ActiveSupport::TestCase
  test "serializes the signed-in user" do
    user = create :user

    assert_equal({ handle: user.handle, is_onboarded: true, is_moderator: false }, Forum::SerializeViewer.(user))
  end

  test "a user who hasn't onboarded" do
    refute Forum::SerializeViewer.(create(:user, :not_onboarded))[:is_onboarded]
  end

  test "a moderator" do
    assert Forum::SerializeViewer.(create(:user, roles: [:moderator]))[:is_moderator]
  end

  test "nil for a signed-out visitor" do
    assert_nil Forum::SerializeViewer.(nil)
  end
end

require "test_helper"

class Moderation::SerializeDisabledUsersTest < ActiveSupport::TestCase
  test "serializes each user with when they were last acted on" do
    moderator = create :user, roles: [:moderator]
    user = create :user, handle: "naughty", name: "Naughty One", moderation_status: :disabled
    action = ModerationAction.create!(actor: moderator, user:, action: "disabled")

    expected = [{
      handle: "naughty",
      name: "Naughty One",
      latest_action_at: action.created_at.iso8601,
      links: { profile: "/profiles/naughty", enable: "/api/v2/moderation/users/naughty/reverse" }
    }]
    assert_equal expected, Moderation::SerializeDisabledUsers.(Moderation::RetrieveDisabledUsers.())
  end
end

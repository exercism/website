require "test_helper"

class Moderation::DismissItemTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  test "dismisses the item, logs the action and leaves the user as they are" do
    moderator = create :user, roles: [:moderator]
    user = create :user
    item = Moderation::CreateReviewItem.(user, user, jev_flagged)

    Moderation::DismissItem.(item, moderator, reason: "Fine")

    assert_equal ["dismissed", moderator], [item.reload.state, item.resolved_by]
    action = ModerationAction.last
    assert_equal [moderator, user, item, "dismissed", "Fine"],
      [action.actor, action.user, action.subject, action.action, action.reason]
    assert user.reload.moderation_none?
  end

  test "tells the moderation pages" do
    user = create :user
    item = Moderation::CreateReviewItem.(user, user, jev_flagged)

    assert_broadcasts(ModeratorsChannel::STREAM, 1) { Moderation::DismissItem.(item, create(:user, roles: [:moderator])) }
  end
end

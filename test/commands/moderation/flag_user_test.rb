require "test_helper"

class Moderation::FlagUserTest < ActiveSupport::TestCase
  test "puts the user in purgatory and creates an item with the text" do
    system_user = create :user, :system
    user = create :user, roles: []

    item = Moderation::FlagUser.(user, source: :jev, reason: "Spam", flagged_question: :spam, text: "Buy now")

    assert user.reload.in_purgatory?
    assert_equal [user, user, "jev", "spam", "Spam", "Buy now", "open"],
      [item.subject, item.user, item.source, item.flagged_question, item.reason, item.content_snapshot, item.state]
    assert_equal [system_user, "purgatory"], [ModerationAction.last.actor, ModerationAction.last.action]
  end

  test "leaves approved, disabled, iHiD and the system user alone" do
    create :user, :system
    users = [
      create(:user, moderation_status: :approved),
      create(:user, moderation_status: :disabled),
      create(:user, id: User::IHID_USER_ID),
      User.system_user
    ]

    users.each { |user| assert_nil Moderation::FlagUser.(user, source: :jev) }

    assert_equal 0, ModerationItem.count
  end

  test "does not add a second item for a user already in purgatory unless it is a report" do
    create :user, :system
    user = create :user, moderation_status: :purgatory

    assert_nil Moderation::FlagUser.(user, source: :jev)
    assert Moderation::FlagUser.(user, source: :report, reporter: create(:user), reason: "Spam")

    assert_equal 1, ModerationItem.count
  end
end

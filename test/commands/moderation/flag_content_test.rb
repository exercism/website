require "test_helper"

class Moderation::FlagContentTest < ActiveSupport::TestCase
  test "flags the record and creates an item with a copy of the text" do
    system_user = create :user, :system
    author = create :user, roles: []
    comment = create :solution_comment, author:, content_markdown: "Visit my site"

    Moderation::FlagContent.(comment, source: :jev, reason: "Spam", flagged_question: :spam)

    assert comment.reload.moderation_flagged?
    comment.update!(content_markdown: "Changed")
    item = ModerationItem.last
    assert_equal [comment, author, "Visit my site", "open"], [item.subject, item.user, item.content_snapshot, item.state]
    action = ModerationAction.last
    assert_equal [system_user, "content_flagged", comment], [action.actor, action.action, action.subject]
  end

  test "flags a student's request text" do
    create :user, :system
    request = create :mentor_request

    Moderation::FlagContent.(request, source: :system, reason: "Odd")

    assert request.reload.moderation_flagged?
    assert_equal request.student, ModerationItem.last.user
  end
end

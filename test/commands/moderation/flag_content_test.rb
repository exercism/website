require "test_helper"

class Moderation::FlagContentTest < ActiveSupport::TestCase
  test "flags a maturing author's content and creates an item with a copy of the text" do
    system_user = create :user, :system
    author = create :user, roles: []
    author.data.update!(insiders_status: :active)
    comment = create :solution_comment, author: author.reload, content_markdown: "Visit my site"

    Moderation::FlagSolutionComment.(comment, source: :jev, reason: "Spam", flagged_question: :spam)

    assert comment.reload.moderation_flagged?
    comment.update!(content_markdown: "Changed")
    item = ModerationItem.last
    assert_equal [comment, author, "Visit my site", "open"], [item.subject, item.user, item.content_snapshot, item.state]
    assert author.reload.moderation_none?
    action = ModerationAction.last
    assert_equal [system_user, "content_flagged", comment], [action.actor, action.action, action.subject]
  end

  test "also puts an untrusted author in purgatory" do
    create :user, :system
    author = create :user, roles: []
    post = create :mentor_discussion_post, author: author

    Moderation::FlagDiscussionPost.(post, source: :jev)

    assert post.reload.moderation_flagged?
    assert author.reload.in_purgatory?
  end

  test "flags a student's request text" do
    create :user, :system
    request = create :mentor_request

    Moderation::FlagMentorRequest.(request, source: :system, reason: "Odd")

    assert request.reload.moderation_flagged?
    assert_equal request.student, ModerationItem.last.user
  end

  test "ignores approved and rejected content, disabled authors and protected users" do
    create :user, :system
    approved = create :solution_comment, moderation_status: :approved
    rejected = create :solution_comment, moderation_status: :rejected
    disabled = create :solution_comment, author: create(:user, moderation_status: :disabled)
    ihid = create :solution_comment, author: create(:user, id: User::IHID_USER_ID)

    [approved, rejected, disabled, ihid].each { |comment| Moderation::FlagSolutionComment.(comment, source: :jev) }

    assert_equal 0, ModerationItem.count
    assert_equal(%w[approved rejected none none], [approved, rejected, disabled, ihid].map { |c| c.reload.moderation_status })
  end
end

require "test_helper"

class Moderation::FlagTest < ActiveSupport::TestCase
  test "flags a maturing author's content and creates an item with a copy of the text" do
    system_user = create :user, :system
    author = create :user, roles: []
    author.data.update!(insiders_status: :active)
    comment = create :solution_comment, author: author.reload, content_markdown: "Visit my site"

    Moderation::Flag.(comment, source: :jev, reason: "Spam", flagged_question: :spam)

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

    Moderation::Flag.(post, source: :jev)

    assert post.reload.moderation_flagged?
    assert author.reload.in_purgatory?
  end

  test "flags a student's request text" do
    create :user, :system
    request = create :mentor_request

    Moderation::Flag.(request, source: :system, reason: "Odd")

    assert request.reload.moderation_flagged?
    assert_equal request.student, ModerationItem.last.user
  end

  test "ignores approved and rejected content, disabled authors and protected users" do
    create :user, :system
    approved = create :solution_comment, moderation_status: :approved
    rejected = create :solution_comment, moderation_status: :rejected
    disabled = create :solution_comment, author: create(:user, moderation_status: :disabled)
    ihid = create :solution_comment, author: create(:user, id: User::IHID_USER_ID)

    [approved, rejected, disabled, ihid].each { |comment| Moderation::Flag.(comment, source: :jev) }

    assert_equal 0, ModerationItem.count
    assert_equal(%w[approved rejected skipped skipped], [approved, rejected, disabled, ihid].map { |c| c.reload.moderation_status })
  end

  test "a report on an untrusted author's record puts them in purgatory with the text, and leaves the record" do
    create :user, :system
    author = create :user, roles: []
    comment = create :solution_comment, author:, content_markdown: "Spammy"

    Moderation::Flag.(comment, source: :report, reason: "Spam", reporter: create(:user, roles: [:staff]))

    assert author.reload.in_purgatory?
    assert comment.reload.moderation_skipped?
    assert_equal [author, "Spammy"], [ModerationItem.last.subject, ModerationItem.last.content_snapshot]
  end

  test "a trusted author's record gets an item and stays visible" do
    create :user, :system
    comment = create :solution_comment, author: create(:user, roles: [:staff])

    Moderation::Flag.(comment, source: :report, reason: "Rude", reporter: create(:user, roles: [:staff]))

    assert comment.reload.moderation_skipped?
    assert_equal comment, ModerationItem.last.subject
  end

  test "a flagged string from an untrusted author puts them in purgatory with the text" do
    create :user, :system
    author = create :user, roles: []

    Moderation::Flag.("Buy my course", author:, source: :jev, reason: "Spam", flagged_question: :spam)

    assert author.reload.in_purgatory?
    item = ModerationItem.last
    assert_equal [author, "Buy my course", "spam"], [item.subject, item.content_snapshot, item.flagged_question]
  end

  test "a flagged string from a maturing author makes an item about them" do
    create :user, :system
    author = create :user, roles: []
    author.data.update!(insiders_status: :active)

    Moderation::Flag.("Buy my course", author: author.reload, source: :jev, reason: "Spam")

    assert author.reload.moderation_none?
    assert_equal [author, "Buy my course"], [ModerationItem.last.subject, ModerationItem.last.content_snapshot]
  end

  test "a string needs an author" do
    assert_raises(ArgumentError) { Moderation::Flag.("Text", source: :jev) }
  end
end

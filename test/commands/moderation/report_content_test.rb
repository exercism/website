require "test_helper"

class Moderation::ReportContentTest < ActiveSupport::TestCase
  setup do
    create :user, :system
    @reporter = create :user, roles: [:staff]
  end

  test "a trusted author's post stays visible and gets an item" do
    comment = create :solution_comment, author: create(:user, roles: [:staff])

    Moderation::ReportContent.(comment, @reporter, "Rude")

    assert comment.reload.moderation_skipped?
    item = ModerationItem.last
    assert_equal ["report", @reporter, "Rude", comment], [item.source, item.reporter, item.reason, item.subject]
  end

  test "a maturing author's post becomes flagged" do
    author = create :user, roles: []
    author.data.update!(insiders_status: :active)
    comment = create :solution_comment, author: author.reload

    Moderation::ReportContent.(comment, @reporter, "Rude")

    assert comment.reload.moderation_flagged?
    assert_equal @reporter, ModerationItem.last.reporter
  end

  test "an untrusted author goes into purgatory with an item that holds the text" do
    author = create :user, roles: []
    comment = create :solution_comment, author:, content_markdown: "Spammy"

    Moderation::ReportContent.(comment, @reporter, "Spam")

    assert author.reload.in_purgatory?
    item = ModerationItem.last
    assert_equal [author, @reporter, "Spammy"], [item.subject, item.reporter, item.content_snapshot]
  end

  test "untrusted users cannot report" do
    comment = create :solution_comment

    assert_raises(Moderation::ReportContent::NotAllowed) { Moderation::ReportContent.(comment, create(:user, roles: []), "Spam") }
    assert_raises(Moderation::ReportContent::NotAllowed) { Moderation::ReportContent.(comment, comment.author, "Spam") }
    assert_equal 0, ModerationItem.count
  end

  test "stops at the daily limit" do
    author = create :user, roles: [:staff]
    Moderation::ReportContent::DAILY_LIMIT.times do
      Moderation::ReportContent.(create(:solution_comment, author:), @reporter, "Rude")
    end

    assert_raises(Moderation::ReportContent::DailyLimitReached) do
      Moderation::ReportContent.(create(:solution_comment, author:), @reporter, "Rude")
    end

    travel 25.hours do
      Moderation::ReportContent.(create(:solution_comment, author:), @reporter, "Rude")
    end
  end

  test "a second report from the same person changes nothing" do
    comment = create :solution_comment, author: create(:user, roles: [:staff])
    Moderation::ReportContent.(comment, @reporter, "Rude")

    Moderation::ReportContent.(comment, @reporter, "Spam")

    assert_equal 1, ModerationItem.count
  end

  test "a forum post goes to the moderators" do
    author = create :user, roles: []
    author.data.update!(insiders_status: :active)
    post = create :forum_post, user: author.reload, content_markdown: "Buy my course"

    Moderation::ReportContent.(post, @reporter, "Spam")

    assert post.reload.moderation_flagged?
    item = ModerationItem.last
    assert_equal [post, post, @reporter, "Buy my course"], [item.subject, item.record, item.reporter, item.content_snapshot]
    assert_equal [post], Moderation::RetrieveOpenItems.(:content, moderator: create(:user, roles: [:moderator])).to_a.map(&:subject)
  end

  test "a ghost user's post stays visible, its author stays out of purgatory, and a moderator gets an item" do
    ghost = create :user, :ghost
    post = create :forum_post, user: ghost, content_markdown: "Buy my course"

    Moderation::ReportContent.(post, @reporter, "Spam")

    assert post.reload.moderation_skipped?
    assert ghost.reload.moderation_none?
    assert_equal [post], Moderation::RetrieveOpenItems.(:content, moderator: create(:user, roles: [:moderator])).to_a.map(&:subject)
  end

  test "reports on approved content are ignored" do
    comment = create :solution_comment, moderation_status: :approved

    Moderation::ReportContent.(comment, @reporter, "Rude")

    assert_equal 0, ModerationItem.count
  end
end

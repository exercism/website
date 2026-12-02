require "test_helper"

class Moderation::ReportContentTest < ActiveSupport::TestCase
  setup do
    create :user, :system
    @reporter = create :user, roles: [:staff]
  end

  test "a trusted author's post stays visible and gets an item" do
    comment = create :solution_comment, author: create(:user, roles: [:staff])

    Moderation::ReportSolutionComment.(comment, @reporter, "Rude")

    assert comment.reload.moderation_none?
    item = ModerationItem.last
    assert_equal ["report", @reporter, "Rude", comment], [item.source, item.reporter, item.reason, item.subject]
  end

  test "a maturing author's post becomes flagged" do
    author = create :user, roles: []
    author.data.update!(insiders_status: :active)
    comment = create :solution_comment, author: author.reload

    Moderation::ReportSolutionComment.(comment, @reporter, "Rude")

    assert comment.reload.moderation_flagged?
    assert_equal @reporter, ModerationItem.last.reporter
  end

  test "an untrusted author goes into purgatory with an item that holds the text" do
    author = create :user, roles: []
    comment = create :solution_comment, author:, content_markdown: "Spammy"

    Moderation::ReportSolutionComment.(comment, @reporter, "Spam")

    assert author.reload.in_purgatory?
    item = ModerationItem.last
    assert_equal [author, @reporter, "Spammy"], [item.subject, item.reporter, item.content_snapshot]
  end

  test "untrusted users cannot report" do
    comment = create :solution_comment

    assert_raises(Moderation::ReportContent::NotAllowed) { Moderation::ReportSolutionComment.(comment, create(:user, roles: []), "Spam") }
    assert_raises(Moderation::ReportContent::NotAllowed) { Moderation::ReportSolutionComment.(comment, comment.author, "Spam") }
    assert_equal 0, ModerationItem.count
  end

  test "stops at the daily limit" do
    author = create :user, roles: [:staff]
    Moderation::ReportContent::DAILY_LIMIT.times do
      Moderation::ReportSolutionComment.(create(:solution_comment, author:), @reporter, "Rude")
    end

    assert_raises(Moderation::ReportContent::DailyLimitReached) do
      Moderation::ReportSolutionComment.(create(:solution_comment, author:), @reporter, "Rude")
    end

    travel 25.hours do
      Moderation::ReportSolutionComment.(create(:solution_comment, author:), @reporter, "Rude")
    end
  end

  test "reports on approved content are ignored" do
    comment = create :solution_comment, moderation_status: :approved

    Moderation::ReportSolutionComment.(comment, @reporter, "Rude")

    assert_equal 0, ModerationItem.count
  end
end

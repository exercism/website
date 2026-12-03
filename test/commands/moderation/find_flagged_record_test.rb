require "test_helper"

class Moderation::FindFlaggedRecordTest < ActiveSupport::TestCase
  setup { create :user, :system }

  test "finds the record that Jev flagged when the user went into purgatory" do
    author = create :user, roles: []
    comment = create(:solution_comment, author:)
    Moderation::Flag.(comment.content_markdown, author, jev_flagged, record: comment)

    assert_equal comment, Moderation::FindFlaggedRecord.(ModerationItem.for_users.find_by!(user: author))
  end

  test "finds a reported record by its text" do
    author = create :user, roles: []
    create :solution_comment, author:, content_markdown: "Something else"
    comment = create :solution_comment, author:, content_markdown: "Buy my course"
    Moderation::Flag.(comment.content_markdown, author, report_cause, record: comment)

    assert_equal comment, Moderation::FindFlaggedRecord.(ModerationItem.for_users.find_by!(user: author))
  end

  test "returns nil for text that was never saved" do
    mentor = create :user, roles: []
    Moderation::Flag.("Buy my course", mentor, jev_flagged)

    assert_nil Moderation::FindFlaggedRecord.(ModerationItem.for_users.find_by!(user: mentor))
  end

  test "ignores an older review item about another record" do
    author = create :user, roles: []
    older = create(:solution_comment, author:)
    travel_to(1.hour.ago) { Moderation::CreateReviewItem.(older, author, jev_flagged) }
    item = Moderation::CreateReviewItem.(author, author, jev_flagged, text: "Never saved")

    assert_nil Moderation::FindFlaggedRecord.(item)
  end
end

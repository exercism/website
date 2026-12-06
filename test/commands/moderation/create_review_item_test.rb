require "test_helper"

class Moderation::CreateReviewItemTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  test "stores the cause, the record and a copy of the record's text" do
    comment = create :solution_comment, content_markdown: "Visit my site"

    item = Moderation::CreateReviewItem.(comment, comment.author, jev_flagged(:abuse), record: comment)

    assert_equal [comment, comment, comment.author], [item.subject, item.record, item.user]
    assert_equal ["jev", "abuse", 0.9, "Visit my site", "open"],
      [item.source, item.flagged_question, item.score.to_f, item.content_snapshot, item.state]
  end

  test "stores a report's reporter and reason, with no score" do
    user = create :user
    reporter = create :user, roles: [:staff]

    item = Moderation::CreateReviewItem.(user, user, report_cause(reporter:, reason: "Rude"), text: "Some text")

    assert_equal ["report", reporter, "Rude", nil, nil, "Some text"],
      [item.source, item.reporter, item.reason, item.score, item.record, item.content_snapshot]
  end

  test "tells the moderation pages" do
    user = create :user

    assert_broadcasts(ModeratorsChannel::STREAM, 1) { Moderation::CreateReviewItem.(user, user, jev_flagged) }
  end
end

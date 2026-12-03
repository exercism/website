require "test_helper"

class Moderation::RecordCheckTest < ActiveSupport::TestCase
  test "records the author, record, result status, scores and flagged question" do
    comment = create :solution_comment
    result = jev_flagged

    check = Moderation::RecordCheck.(comment.author, result, record: comment)

    assert_equal [comment.author, comment, "flagged", "spam"],
      [check.user, check.record, check.result_status, check.flagged_question]
    assert_equal 0.9, check.scores["spam"]
  end

  test "records a check of text that was never saved" do
    user = create :user

    check = Moderation::RecordCheck.(user, Moderation::Result.unavailable)

    assert_equal [user, nil, "unavailable", {}], [check.user, check.record, check.result_status, check.scores]
  end
end

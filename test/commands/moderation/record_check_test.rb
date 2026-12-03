require "test_helper"

class Moderation::RecordCheckTest < ActiveSupport::TestCase
  test "records the result status, scores and flagged question" do
    comment = create :solution_comment
    scores = { "spam" => 0.9, "abuse" => 0.0, "inappropriate" => 0.0 }
    result = Moderation::Result.flagged(question: :spam, scores:)

    check = Moderation::RecordCheck.(comment, result)

    assert_equal [comment, "flagged", scores, "spam"], [check.content, check.result_status, check.scores, check.flagged_question]
  end

  test "records an unavailable check with no scores" do
    check = Moderation::RecordCheck.(create(:solution_comment), Moderation::Result.unavailable)

    assert_equal ["unavailable", {}, nil], [check.result_status, check.scores, check.flagged_question]
  end
end

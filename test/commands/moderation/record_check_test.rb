require "test_helper"

class Moderation::RecordCheckTest < ActiveSupport::TestCase
  test "records the author, content, result status, scores and flagged question" do
    comment = create :solution_comment
    scores = { "spam" => 0.9, "abuse" => 0.0, "inappropriate" => 0.0 }
    result = Moderation::Result.flagged(question: :spam, scores:)

    check = Moderation::RecordCheck.(comment.author, result, content: comment)

    assert_equal [comment.author, comment, "flagged", scores, "spam"],
      [check.user, check.content, check.result_status, check.scores, check.flagged_question]
  end

  test "records a check of text that was never saved" do
    user = create :user

    check = Moderation::RecordCheck.(user, Moderation::Result.unavailable)

    assert_equal [user, nil, "unavailable", {}], [check.user, check.content, check.result_status, check.scores]
  end
end

require "test_helper"

class Moderation::ResultTest < ActiveSupport::TestCase
  test "not_flagged has no question and no reason" do
    result = Moderation::Result.not_flagged

    refute result.flagged?
    assert_nil result.flagged_question
    assert_nil result.reason
  end

  test "flagged has the question, the scores and a reason" do
    result = Moderation::Result.flagged(question: :spam, scores: { spam: 0.9 })

    assert result.flagged?
    assert_equal :spam, result.flagged_question
    assert_equal({ spam: 0.9 }, result.scores)
    assert_equal "Jev flagged this: Is this spam or self-promotion? (score 0.9)", result.reason
  end
end

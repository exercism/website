require "test_helper"

class Moderation::ResultTest < ActiveSupport::TestCase
  test "passed keeps the scores and has no question or reason" do
    result = Moderation::Result.passed(scores: { spam: 0.1 })

    assert result.passed?
    refute result.flagged?
    assert_equal({ spam: 0.1 }, result.scores)
    assert_nil result.flagged_question
    assert_nil result.reason
  end

  test "skipped and unavailable are neither passed nor flagged" do
    assert Moderation::Result.skipped.skipped?
    assert Moderation::Result.unavailable.unavailable?
    refute Moderation::Result.skipped.passed?
    refute Moderation::Result.unavailable.flagged?
  end

  test "flagged has the question, the scores and a reason" do
    result = Moderation::Result.flagged(question: :spam, scores: { spam: 0.9 })

    assert result.flagged?
    assert_equal :spam, result.flagged_question
    assert_equal({ spam: 0.9 }, result.scores)
    assert_equal "Jev flagged this: Is this spam or self-promotion? (score 0.9)", result.reason
  end

  test "initial_status gives the status of a first post" do
    assert_equal :checked, Moderation::Result.passed(scores: {}).initial_status
    assert_equal :skipped, Moderation::Result.skipped.initial_status
    assert_equal :unclassified, Moderation::Result.unavailable.initial_status
  end
end

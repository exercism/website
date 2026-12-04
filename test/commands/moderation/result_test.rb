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

  test "unavailable is neither passed nor flagged" do
    assert Moderation::Result.unavailable.unavailable?
    refute Moderation::Result.unavailable.passed?
    refute Moderation::Result.unavailable.flagged?
  end

  test "flagged has the question, the scores and a reason" do
    result = Moderation::Result.flagged(question: :spam, scores: { spam: 0.9 })

    assert result.flagged?
    assert_equal :spam, result.flagged_question
    assert_equal({ spam: 0.9 }, result.scores)
    assert_equal "Our classifier flagged this as spam (score 0.9)", result.reason
  end

  test "score is the flagged question's score, and nil unless Jev flagged the text" do
    scores = { spam: 0.1, abuse: 0.93, inappropriate: 0.2 }

    assert_in_delta 0.93, Moderation::Result.flagged(question: :abuse, scores:).score
    assert_nil Moderation::Result.passed(scores:).score
    assert_nil Moderation::Result.unavailable.score
  end

  test "names an off-topic flag in its reason" do
    result = Moderation::Result.flagged(question: :offtopic, scores: { offtopic: 0.94 })

    assert_equal "Our classifier flagged this as off-topic (score 0.94)", result.reason
  end
end

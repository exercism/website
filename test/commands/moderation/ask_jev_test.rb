require "test_helper"

class Moderation::AskJevTest < ActiveSupport::TestCase
  test "scores every question and flags nothing until the call to Jev is built" do
    result = Moderation::AskJev.("Hello")

    assert_equal %i[spam abuse inappropriate], result.scores.keys
    refute result.flagged?
    assert_nil result.flagged_question
  end

  test "flags the first question over its own threshold" do
    Moderation::AskJev.any_instance.stubs(:request_scores).returns(spam: 0.79, abuse: 0.8, inappropriate: 0.95)

    result = Moderation::AskJev.("Hello")

    assert result.flagged?
    assert_equal :abuse, result.flagged_question
    assert_match(/abusive, harassing or hateful/, result.reason)
  end

  test "does not flag scores under their thresholds" do
    Moderation::AskJev.any_instance.stubs(:request_scores).returns(spam: 0.79, abuse: 0.5, inappropriate: 0.0)

    refute Moderation::AskJev.("Hello").flagged?
  end
end

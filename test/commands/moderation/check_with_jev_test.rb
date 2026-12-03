require "test_helper"

class Moderation::CheckWithJevTest < ActiveSupport::TestCase
  test "scores every question and flags nothing until the call to Jev is built" do
    result = Moderation::CheckWithJev.("Hello")

    assert_equal %i[spam abuse inappropriate], result.scores.keys
    refute result.flagged?
    assert_nil result.flagged_question
  end

  test "flags the first question over its own threshold" do
    Moderation::CheckWithJev.any_instance.stubs(:scores).returns(spam: 0.79, abuse: 0.8, inappropriate: 0.95)

    result = Moderation::CheckWithJev.("Hello")

    assert result.flagged?
    assert_equal :abuse, result.flagged_question
    assert_match(/abusive, harassing or hateful/, result.reason)
  end

  test "does not flag scores under their thresholds" do
    Moderation::CheckWithJev.any_instance.stubs(:scores).returns(spam: 0.79, abuse: 0.5, inappropriate: 0.0)

    refute Moderation::CheckWithJev.("Hello").flagged?
  end
end

require "test_helper"

class Submission::TestRun::ProcessClientSideResultsTest < ActiveSupport::TestCase
  test "keeps only well-formed warnings from the browser" do
    submission = create :submission
    iteration = create(:iteration, submission:)
    results = {
      version: 3,
      status: "pass",
      tests: [],
      warnings: [
        { message: "unused variable", file: "lib/two_fer.ex", line: 3, column: 5 },
        { message: "<b>bold</b>", file: ["lib/two_fer.ex"], line: "3", column: 1.5 },
        { message: nil },
        []
      ]
    }

    Submission::TestRun::ProcessClientSideResults.(submission, results.to_json)

    expected = [
      { message: "unused variable", file: "lib/two_fer.ex", line: 3, column: 5 },
      { message: "<b>bold</b>", file: nil, line: nil, column: nil }
    ]
    assert_equal expected, submission.reload.test_run.warnings
    assert_equal :actionable_automated_feedback, iteration.solution.reload.iteration_status
  end
end

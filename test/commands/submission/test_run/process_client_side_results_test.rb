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
        { message: "unused variable", file: "lib/two_fer.ex", start_line: 3, start_column: 5, end_line: 3, end_column: 11 },
        { message: "<b>bold</b>", file: ["lib/two_fer.ex"], start_line: "3", start_column: 1.5 },
        { message: nil },
        []
      ]
    }

    Submission::TestRun::ProcessClientSideResults.(submission, results.to_json)

    expected = [
      { message: "unused variable", file: "lib/two_fer.ex", start_line: 3, start_column: 5, end_line: 3, end_column: 11 },
      { message: "<b>bold</b>", file: nil, start_line: nil, start_column: nil, end_line: nil, end_column: nil }
    ]
    assert_equal expected, submission.reload.test_run.warnings
    assert_equal :actionable_automated_feedback, iteration.solution.reload.iteration_status
  end
end

require 'test_helper'

class SerializeIterationsTest < ActiveSupport::TestCase
  test "n+1s handled correctly" do
    create_np1_data

    Bullet.profile do
      SerializeIterations.(Iteration.all)
    end
  end

  test "counts the warnings from each submission's latest test run" do
    solution = create :practice_solution
    with_warnings = create(:submission, solution:, tests_status: :passed)
    without_warnings = create(:submission, solution:, tests_status: :passed)
    create(:iteration, solution:, submission: with_warnings)
    create(:iteration, solution:, submission: without_warnings)

    create :submission_test_run, submission: with_warnings
    create :submission_test_run, submission: with_warnings, raw_results: {
      version: 3, status: "pass", tests: [], warnings: [{ message: "unused variable" }]
    }
    create :submission_test_run, submission: without_warnings, raw_results: {
      version: 3, status: "pass", tests: [], warnings: [{ message: "unused variable" }]
    }
    create :submission_test_run, submission: without_warnings

    serialized = SerializeIterations.(Iteration.where(solution:).order(:idx))

    assert_equal [1, 0], serialized.pluck(:num_actionable_automated_comments)
  end
end

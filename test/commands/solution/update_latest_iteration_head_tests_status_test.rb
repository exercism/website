require "test_helper"

class Solution::UpdateLatestIterationHeadTestsStatusTest < ActiveSupport::TestCase
  test "updates latest iteration head tests status when status is different" do
    new_status = :passed
    solution = create(:practice_solution, latest_iteration_head_tests_status: :queued)

    Solution::UpdateLatestIterationHeadTestsStatus.(solution, new_status)

    assert_equal new_status, solution.latest_iteration_head_tests_status
  end

  test "does not update solution when status is the same" do
    updated_at = Time.current - 1.week
    solution = create(:practice_solution, updated_at:)

    Solution::UpdateLatestIterationHeadTestsStatus.(solution, solution.latest_iteration_head_tests_status)

    assert_equal updated_at, solution.updated_at
  end
end

require "test_helper"

class Submission::TestRun::ProcessClientSideResultsTest < ActiveSupport::TestCase
  test "creates a test run from the client-side results" do
    submission = create :submission
    results = { 'status' => 'pass', 'tests' => [] }.to_json

    Submission::TestRun::ProcessClientSideResults.(submission, results)

    test_run = submission.test_runs.last
    assert test_run
    assert_equal submission.git_sha, test_run.git_sha
    assert_equal submission.git_important_files_hash, test_run.git_important_files_hash
  end
end

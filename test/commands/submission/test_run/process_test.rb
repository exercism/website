require 'test_helper'

class Submission::TestRun::ProcessTest < ActiveSupport::TestCase
  test "should not do anything if the test run is not pending" do
    submission = create :submission
    job = create_test_runner_job!(submission, execution_status: 200, results: {})

    submission.tests_cancelled!
    Submission::TestRun::Process.(job)

    assert submission.reload.tests_cancelled?
    assert_equal :cancelled, submission.test_run.status
  end

  test "creates test_run record" do
    submission = create :submission
    ops_status = 201
    status = "foobar"
    message = "some barfoo message"
    tests = [{ 'foo' => 'bar' }]
    results = { 'features' => { 'tests' => ['results_per_test'] }, 'status' => status, 'message' => message, 'tests' => tests }
    job = create_test_runner_job!(submission, execution_status: ops_status, results:)

    Submission::TestRun::Process.(job)

    tr = submission.reload.test_run

    assert_equal ops_status, tr.ops_status
    assert_equal status.to_sym, tr.status
    assert_equal message, tr.message
    assert_equal({ tests: %i[results_per_test], programs: [] }, tr.features)
    assert_equal results, tr.send(:raw_results)
  end

  test "handle ops error" do
    submission = create :submission
    results = { 'status' => 'pass', 'message' => "", 'tests' => [] }
    job = create_test_runner_job!(submission, execution_status: 500, results:)

    Submission::TestRun::Process.(job)

    assert submission.reload.tests_exceptioned?
  end

  test "handle ops error with no execution output" do
    submission = create :submission
    job = create_test_runner_job!(submission, execution_status: 500)

    Submission::TestRun::Process.(job)

    assert submission.reload.tests_exceptioned?
  end

  test "handle empty results.json in execution output" do
    submission = create :submission
    job = create_tooling_job!(
      submission,
      :test_runner,
      execution_status: 200,
      execution_output: { "results.json" => "" },
      source: { 'exercise_git_sha' => submission.git_sha }
    )

    Submission::TestRun::Process.(job)

    assert submission.reload.tests_exceptioned?
  end

  test "handle invalid UTF-8 in results.json without raising" do
    submission = create :submission
    job = create_test_runner_job!(
      submission,
      execution_status: 200,
      results: { 'status' => 'pass', 'tests' => [] }
    )

    invalid_bytes = "\xFF\xFE".dup.force_encoding('UTF-8')
    job.stubs(:execution_output).returns({ 'results.json' => invalid_bytes })

    # This should not raise ArgumentError: invalid byte sequence in UTF-8
    Submission::TestRun::Process.(job)

    assert submission.reload.tests_exceptioned?
  end

  test "does not report JSON parse errors to Sentry" do
    submission = create :submission
    job = create_tooling_job!(
      submission,
      :test_runner,
      execution_status: 200,
      execution_output: { "results.json" => "Hello, World!" },
      source: { 'exercise_git_sha' => submission.git_sha }
    )

    Sentry.expects(:capture_exception).never

    Submission::TestRun::Process.(job)

    assert submission.reload.tests_exceptioned?
  end

  test "handle tests pass" do
    submission = create :submission
    results = { 'status' => 'pass', 'message' => "", 'tests' => [] }
    job = create_test_runner_job!(submission, execution_status: 200, results:)

    Submission::TestRun::Process.(job)

    assert submission.reload.tests_passed?
  end

  test "handle tests fail" do
    submission = create :submission
    results = { 'status' => 'fail', 'message' => "", 'tests' => [] }
    job = create_test_runner_job!(submission, execution_status: 200, results:)

    # Cancel representation and analysis
    ToolingJob::Cancel.expects(:call).with(submission.uuid, :analyzer)
    ToolingJob::Cancel.expects(:call).with(submission.uuid, :representer)

    Submission::TestRun::Process.(job)

    assert submission.reload.tests_failed?
  end

  test "handle tests error" do
    submission = create :submission
    results = { 'status' => 'error', 'message' => "", 'tests' => [] }
    job = create_test_runner_job!(submission, execution_status: 200, results:)

    # Cancel representation and analysis
    ToolingJob::Cancel.expects(:call).with(submission.uuid, :analyzer)
    ToolingJob::Cancel.expects(:call).with(submission.uuid, :representer)

    Submission::TestRun::Process.(job)

    assert submission.reload.tests_errored?
  end

  test "handle bad status" do
    submission = create :submission
    results = { 'status' => 'oops', 'message' => "", 'tests' => [] }
    job = create_test_runner_job!(submission, execution_status: 200, results:)

    Submission::TestRun::Process.(job)

    assert submission.reload.tests_exceptioned?
  end

  test "doesn't update status for wrong git_sha" do
    submission = create :submission
    results = { 'status' => 'pass', 'message' => "", 'tests' => [] }
    job = create_test_runner_job!(submission, execution_status: 200, results:,
      git_sha: 'ae1a56deb0941ac53da22084af8eb6107d4b5c3a')

    assert submission.reload.tests_not_queued? # Sanity

    Submission::TestRun::Process.(job)

    assert submission.reload.tests_not_queued?
  end

  test "broadcast without iteration" do
    submission = create :submission
    results = { 'status' => 'pass', 'message' => "", 'tests' => [] }
    job = create_test_runner_job!(submission, execution_status: 200, results:)

    SubmissionChannel.expects(:broadcast!).with(submission)
    Submission::TestRunsChannel.expects(:broadcast!).with(kind_of(Submission::TestRun))

    Submission::TestRun::Process.(job)

    assert submission.test_run
  end

  test "broadcast with iteration" do
    submission = create :submission
    iteration = create(:iteration, submission:)
    results = { 'status' => 'pass', 'message' => "", 'tests' => [] }
    job = create_test_runner_job!(submission, execution_status: 200, results:)

    IterationChannel.expects(:broadcast!).with(iteration)
    SubmissionChannel.expects(:broadcast!).with(submission)
    Submission::TestRunsChannel.expects(:broadcast!).with(kind_of(Submission::TestRun))

    Submission::TestRun::Process.(job)
  end

  test "does not broadcast for solution run" do
    # see changes solution not submission for solution run for explanation of this setup
    exercise = create :practice_exercise, git_important_files_hash: 'da39a3ee5e6b4b0d3255bfef95601890afd80709'
    solution = create(:practice_solution, :published, exercise:)
    submission = create :submission, solution:, git_sha: "b72b0958a135cddd775bf116c128e6e859bf11e4"
    create(:iteration, solution:, submission:)

    results = { 'status' => 'pass', 'message' => "", 'tests' => [] }
    job = create_test_runner_job!(create(:submission), execution_status: 200, results:,
      git_sha: "ae1a56deb0941ac53da22084af8eb6107d4b5c3a")

    IterationChannel.expects(:broadcast!).never
    SubmissionChannel.expects(:broadcast!).never
    Submission::TestRunsChannel.expects(:broadcast!).never

    Submission::TestRun::Process.(job)
  end

  test "changes solution not submission for solution run" do
    # Set the exercise and test run to be one sha, and the solution to be a different one
    # da39a3ee5e6b4b0d3255bfef95601890afd80709 is the hash of b72b0958a135cddd775bf116c128e6e859bf11e4
    exercise = create :practice_exercise, git_important_files_hash: 'da39a3ee5e6b4b0d3255bfef95601890afd80709'
    solution = create(:practice_solution, :published, exercise:)
    submission = create :submission, solution:, git_sha: "b72b0958a135cddd775bf116c128e6e859bf11e4"
    create(:iteration, solution:, submission:)
    results = { 'status' => 'pass', 'message' => "", 'tests' => [] }
    job = create_test_runner_job!(submission, execution_status: 200, results:,
      git_sha: "ae1a56deb0941ac53da22084af8eb6107d4b5c3a")

    Submission::TestRun::Process.(job)

    assert submission.reload.tests_not_queued?
    assert submission.solution.reload.published_iteration_head_tests_status_passed?
    assert submission.solution.reload.latest_iteration_head_tests_status_passed?
  end

  test "changes solution and submission if they're the same" do
    exercise = create :practice_exercise
    solution = create :practice_solution, :published, exercise:, git_sha: exercise.git_sha
    submission = create :submission, solution:, git_sha: exercise.git_sha
    create(:iteration, solution:, submission:)
    results = { 'status' => 'pass', 'message' => "", 'tests' => [] }
    job = create_test_runner_job!(submission, execution_status: 200, results:, git_sha: exercise.git_sha)

    Submission::TestRun::Process.(job)

    assert submission.reload.tests_passed?
    assert submission.solution.reload.published_iteration_head_tests_status_passed?
  end

  test "auto updates version if applicable" do
    exercise = create :practice_exercise
    solution = create :practice_solution, :published, exercise:, git_sha: "foobar"
    submission = create(:submission, solution:)
    create(:iteration, solution:, submission:)
    results = { 'status' => 'pass', 'message' => "", 'tests' => [] }
    job = create_test_runner_job!(submission, execution_status: 200, results:, git_sha: exercise.git_sha)

    # Sanity check
    refute_equal exercise.git_sha, solution.reload.git_sha

    Submission::TestRun::Process.(job)

    assert_equal exercise.git_sha, solution.reload.git_sha
  end

  test "calls update num submissions on representation" do
    solution = create :practice_solution, :published
    exercise = solution.exercise
    submission = create(:submission, solution:)
    representation = create :exercise_representation, ast_digest: 'foo', exercise:, source_submission: submission
    create(:submission_representation, ast_digest: representation.ast_digest, submission:)

    results = { 'status' => 'pass', 'message' => "", 'tests' => [] }
    job = create_test_runner_job!(submission, execution_status: 200, results:)

    Exercise::Representation::UpdateNumSubmissions.expects(:defer).with(representation)
    Submission::TestRun::Process.(job)
  end

  test "a repeated delivery of the job does nothing" do
    submission = create :submission
    results = { 'status' => 'fail', 'message' => "", 'tests' => [] }
    job = create_test_runner_job!(submission, execution_status: 200, results:)
    Submission::TestRun::Process.(job)

    ToolingJob::Cancel.expects(:call).never
    SubmissionChannel.expects(:broadcast!).never
    Submission::TestRunsChannel.expects(:broadcast!).never
    Solution::SyncLatestIterationHeadTestsStatus.expects(:call).never

    Submission::TestRun::Process.(job)

    assert_equal 1, Submission::TestRun.where(tooling_job_id: job.id).count
    assert submission.reload.tests_failed?
  end

  test "takes the hash recorded in the job" do
    exercise = create :practice_exercise, git_important_files_hash: "kept-hash"
    solution = create(:practice_solution, exercise:, git_sha: "old-sha")
    submission = create(:submission, solution:, git_sha: "old-sha")
    results = { 'status' => 'pass', 'message' => "", 'tests' => [] }
    job = create_tooling_job!(
      submission, :test_runner,
      execution_status: 200,
      execution_output: { "results.json" => results.to_json },
      source: { 'exercise_git_sha' => exercise.git_sha },
      context: { git_important_files_hash: "kept-hash" }
    )

    # The exercise moves on before the run finishes
    exercise.update_columns(git_sha: "newer-sha")
    Submission::TestRun::Process.(Exercism::ToolingJob.find(job.id))

    test_run = submission.test_runs.last
    assert_equal "kept-hash", test_run.git_important_files_hash
    assert_equal test_run, submission.head_test_run
  end

  test "works out the hash for a job queued with no hash recorded" do
    submission = create :submission, git_important_files_hash: "submission-hash"
    results = { 'status' => 'pass', 'message' => "", 'tests' => [] }
    job = create_tooling_job!(
      submission, :test_runner,
      execution_status: 200,
      execution_output: { "results.json" => results.to_json },
      source: { 'exercise_git_sha' => submission.git_sha },
      context: {}
    )

    Submission::TestRun::Process.(Exercism::ToolingJob.find(job.id))

    assert_equal "submission-hash", submission.test_runs.last.git_important_files_hash
  end
end

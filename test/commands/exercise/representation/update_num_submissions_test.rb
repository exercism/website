require "test_helper"

class Exercise::Representation::UpdateNumSubmissionsTest < ActiveSupport::TestCase
  test "recalculates num_submissions" do
    exercise = create :practice_exercise
    submission = create :submission, solution: (create :practice_solution, exercise:), tests_status: :passed
    representation = create :exercise_representation, ast_digest: 'foo', exercise:, source_submission: submission
    create(:submission_representation, ast_digest: 'foo', submission:)

    # Other submissions with same digest
    create :submission_representation, ast_digest: 'foo',
      submission: create(:submission, solution: (create :practice_solution, exercise:), tests_status: :passed)
    create :submission_representation, ast_digest: 'foo',
      submission: create(:submission, solution: (create :practice_solution, exercise:), tests_status: :passed)

    # Other submission with different digest
    create :submission_representation, ast_digest: 'bar',
      submission: create(:submission, solution: (create :practice_solution, exercise:), tests_status: :passed)

    # Sanity check
    assert_equal 1, representation.num_submissions

    Exercise::Representation::UpdateNumSubmissions.(representation)

    assert_equal 3, representation.reload.num_submissions
  end

  test "num_submissions is unique per submission" do
    exercise = create :practice_exercise
    submission = create :submission, solution: (create :practice_solution, exercise:), tests_status: :passed
    representation = create :exercise_representation, ast_digest: 'foo', exercise:, source_submission: submission

    # Sanity check
    assert_equal 1, representation.num_submissions

    create(:submission_representation, ast_digest: representation.ast_digest, submission:)
    create(:submission_representation, ast_digest: representation.ast_digest, submission:)
    create(:submission_representation, ast_digest: representation.ast_digest, submission:)

    # Sanity check
    assert_equal 1, representation.num_submissions

    Exercise::Representation::UpdateNumSubmissions.(representation)

    assert_equal 1, representation.reload.num_submissions
  end

  test "is 0 if no submission has passed" do
    exercise = create :practice_exercise
    submission = create :submission, solution: (create :practice_solution, exercise:), tests_status: :failed
    representation = create :exercise_representation, ast_digest: 'foo', exercise:, source_submission: submission
    create(:submission_representation, ast_digest: 'foo', submission:)

    create :submission_representation, ast_digest: 'foo',
      submission: create(:submission, solution: (create :practice_solution, exercise:), tests_status: :errored)
    create :submission_representation, ast_digest: 'foo',
      submission: create(:submission, solution: (create :practice_solution, exercise:), tests_status: :queued)

    representation.update_column(:num_submissions, 0)

    Exercise::Representation::UpdateNumSubmissions.(representation)

    assert_equal 0, representation.reload.num_submissions
  end

  test "counts every submission once one has passed" do
    exercise = create :practice_exercise
    submission = create :submission, solution: (create :practice_solution, exercise:), tests_status: :passed
    representation = create :exercise_representation, ast_digest: 'foo', exercise:, source_submission: submission
    create(:submission_representation, ast_digest: 'foo', submission:)

    # Other submissions with same digest
    create :submission_representation, ast_digest: 'foo',
      submission: create(:submission, solution: (create :practice_solution, exercise:), tests_status: :failed)
    create :submission_representation, ast_digest: 'foo',
      submission: create(:submission, solution: (create :practice_solution, exercise:), tests_status: :queued)

    # Sanity check
    representation.update_column(:num_submissions, 0)
    assert_equal 0, representation.num_submissions

    Exercise::Representation::UpdateNumSubmissions.(representation)

    assert_equal 3, representation.reload.num_submissions
  end

  test "skips the passed check if the count is already positive" do
    exercise = create :practice_exercise
    submission = create :submission, solution: (create :practice_solution, exercise:), tests_status: :errored
    representation = create :exercise_representation, ast_digest: 'foo', exercise:, source_submission: submission
    create(:submission_representation, ast_digest: 'foo', submission:)
    create :submission_representation, ast_digest: 'foo',
      submission: create(:submission, solution: (create :practice_solution, exercise:), tests_status: :exceptioned)

    representation.update_column(:num_submissions, 1)

    assert_no_queries_match(/tests_status/) do
      Exercise::Representation::UpdateNumSubmissions.(representation)
    end

    assert_equal 2, representation.reload.num_submissions
  end

  test "a new representation is counted once its first submission passes" do
    exercise = create :practice_exercise
    submission = create :submission, exercise:, tests_status: :queued
    create(:submission_representation, ast_digest: 'foo', submission:)

    representation = Exercise::Representation::CreateOrUpdate.(submission, 'ast', 'foo', {}, 1, 1, Time.current, "some_git_sha")
    perform_enqueued_jobs

    assert_equal 0, representation.reload.num_submissions

    results = { 'status' => 'pass', 'message' => "", 'tests' => [] }
    Submission::TestRun::Process.(create_test_runner_job!(submission, execution_status: 200, results:))
    perform_enqueued_jobs

    assert_equal 1, representation.reload.num_submissions
  end

  test "hello-world is always 0" do
    exercise = create :practice_exercise, slug: 'hello-world'
    submission = create :submission, solution: (create :practice_solution, exercise:), tests_status: :passed
    representation = create :exercise_representation, ast_digest: 'foo', exercise:, source_submission: submission
    create(:submission_representation, ast_digest: 'foo', submission:)

    # Sanity check
    representation.update_column(:num_submissions, 5)
    assert_equal 5, representation.num_submissions

    Exercise::Representation::UpdateNumSubmissions.(representation)

    assert_equal 0, representation.reload.num_submissions
  end
end

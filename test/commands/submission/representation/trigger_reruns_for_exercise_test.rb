require "test_helper"

class Submission::Representation::TriggerRerunsForExerciseTest < ActiveSupport::TestCase
  test "runs for all iteration submissions" do
    exercise = create :practice_exercise
    submission = create :submission, solution: create(:practice_solution, exercise:, user: create(:user))
    create(:iteration, submission:)

    # This one doesn't have an iteration, so shouldn't be rerun
    create :submission, solution: create(:practice_solution, exercise:, user: create(:user))

    Submission::Representation::Init.expects(:call).with(submission, type: :exercise, git_sha: "HEAD", run_in_background: true)
    Submission::Representation::TriggerRerunsForExercise.(exercise)
  end

  test "reruns submissions with deleted iterations, and skips other exercises" do
    exercise = create :practice_exercise
    submission = create :submission, solution: create(:practice_solution, exercise:, user: create(:user))
    create(:iteration, submission:, deleted_at: Time.current)

    other_submission = create :submission, solution: create(:practice_solution, user: create(:user))
    create(:iteration, submission: other_submission)

    Submission::Representation::Init.expects(:call).with(submission, type: :exercise, git_sha: "HEAD", run_in_background: true)
    Submission::Representation::TriggerRerunsForExercise.(exercise)
  end

  test "reads the exercise's submissions by exercise_id" do
    exercise = create :practice_exercise
    submission = create :submission, solution: create(:practice_solution, exercise:, user: create(:user))
    create(:iteration, submission:)

    Submission::Representation::Init.stubs(:call)
    assert_queries_match(/FROM "submissions" INNER JOIN "iterations" .* WHERE "submissions"."exercise_id" = /, count: 1) do
      Submission::Representation::TriggerRerunsForExercise.(exercise)
    end
  end
end

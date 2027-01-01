class Submission::Representation::TriggerRerunsForExercise
  include Mandate

  queue_as :background

  initialize_with :exercise

  def call
    # Reading the submissions through index_submissions_on_exercise_id_and_id lets
    # each batch start from the last id of the batch before it. Iterations have no
    # exercise_id, so exercise.iterations walked every iteration in id order.
    Submission.where(exercise:).has_iteration.find_each do |submission|
      Submission::Representation::Init.(submission, type: :exercise, git_sha:, run_in_background: true)
    end
  end

  # Always use the exercise git_sha here, not the submission one.
  # We want to run against the latest version.
  delegate :git_sha, to: :exercise
end

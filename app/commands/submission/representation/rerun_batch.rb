# Reruns the next 50 of an exercise's submissions, newest first, then queues the
# next 50. Once there are none left, FinishRerun takes over.
class Submission::Representation::RerunBatch
  include Mandate
  include Submission::Representation::SkipsBrokenItems

  queue_as :background

  initialize_with :exercise, before_id: nil

  def call
    submissions.each do |submission|
      skipping_if_broken(submission) { Submission::Representation::Generate.(submission, submission.git_sha, reason: :rerun) }
    end

    queue_next_step!
  end

  private
  def queue_next_step!
    return Submission::Representation::FinishRerun.defer(exercise) if submissions.empty?

    self.class.defer(exercise, before_id: submissions.last.id)
  end

  # Newest first, so that a new representation starts with the latest
  # last_submitted_at. Each batch starts below the lowest id of the one before.
  memoize
  def submissions
    scope = Submission.where(exercise_id: exercise.id).joins(:iteration)
    scope = scope.where(id: ...before_id) if before_id
    scope.includes(:track, :exercise, :solution).order(id: :desc).limit(BATCH_SIZE).to_a
  end

  BATCH_SIZE = 50
  private_constant :BATCH_SIZE
end

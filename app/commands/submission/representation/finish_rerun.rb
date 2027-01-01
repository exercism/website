# Moves the next 500 of an exercise's published solutions to their new
# representations after its rerun, then queues the next 500. Once there are
# none left, RecacheAfterRerun takes over.
class Submission::Representation::FinishRerun
  include Mandate

  queue_as :background

  initialize_with :exercise, after_id: 0

  def call
    Solution.where(id: solution_ids).order(:id).each { |solution| move!(solution) }
    queue_next_step!
  rescue StandardError => e
    Sentry.capture_exception(e)

    raise
  end

  private
  def move!(solution)
    Solution::UpdatePublishedExerciseRepresentation.(solution, rerun: true)
  rescue *Submission::Representation::RerunBatch::SYSTEM_ERRORS
    raise
  rescue StandardError => e
    Sentry.capture_exception(e, extra: { solution_id: solution.id })
  end

  def queue_next_step!
    return Submission::Representation::RecacheAfterRerun.defer(exercise) if solution_ids.empty?

    self.class.defer(exercise, after_id: solution_ids.last)
  end

  # This reads the index on the exercise and status, so it doesn't read other
  # exercises' solutions.
  memoize
  def solution_ids
    Solution.where(exercise_id: exercise.id, status: :published).where("id > ?", after_id).
      order(:id).limit(BATCH_SIZE).pluck(:id)
  end

  BATCH_SIZE = 500
  private_constant :BATCH_SIZE
end

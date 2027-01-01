# Recaches the next 200 of an exercise's representations after its rerun, then
# queues the next 200, until every representation has been recached.
class Submission::Representation::RecacheAfterRerun
  include Mandate

  queue_as :background

  initialize_with :exercise, after_id: 0

  def call
    Exercise::Representation.where(id: representation_ids).includes(:exercise).order(:id).each { |representation| recache!(representation) }
    queue_next_batch!
  rescue StandardError => e
    Sentry.capture_exception(e)

    raise
  end

  private
  def recache!(representation)
    Exercise::Representation::Recache.(representation, count_submissions_now: true)
  rescue *Submission::Representation::RerunBatch::SYSTEM_ERRORS
    raise
  rescue StandardError => e
    Sentry.capture_exception(e, extra: { exercise_representation_id: representation.id })
  end

  def queue_next_batch!
    return if representation_ids.empty?

    self.class.defer(exercise, after_id: representation_ids.last)
  end

  memoize
  def representation_ids
    Exercise::Representation.where(exercise_id: exercise.id).where("id > ?", after_id).
      order(:id).limit(BATCH_SIZE).pluck(:id)
  end

  BATCH_SIZE = 200
  private_constant :BATCH_SIZE
end

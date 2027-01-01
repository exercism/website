# Reruns one chunk of an exercise's submissions, newest first, then queues the
# next chunk. Only one chunk of an exercise runs at a time, so reruns of the
# same exercise never wait for each other's locks. Once a chunk comes back
# empty, every submission has been rerun, and FinishRerun takes over.
#
# A chunk that fails is retried as a whole. Each rerun changes nothing the
# second time, so a chunk can also run again after a restart.
class Submission::Representation::RerunBatch
  include Mandate

  queue_as :background

  initialize_with :exercise, before_id: nil

  def call
    hold_finish!
    rerun_submissions!
    queue_next_step!
  rescue StandardError => e
    Sentry.capture_exception(e)

    raise
  end

  private
  # While the chain runs, results mustn't schedule FinishRerun, because the
  # chain queues it once it reaches the end (see ScheduleFinishRerun).
  def hold_finish!
    Rails.cache.write(Submission::Representation::ScheduleFinishRerun.cache_key(exercise), true, expires_in: 1.day)
  end

  def rerun_submissions!
    submissions.each { |submission| Submission::Representation::Rerun.(submission) }
  end

  def queue_next_step!
    return Submission::Representation::FinishRerun.defer(exercise) if submissions.empty?

    self.class.defer(exercise, before_id: submissions.last.id)
  end

  # Newest first, so that a new representation starts with the latest
  # last_submitted_at. Each chunk starts below the lowest id of the chunk before
  # it, so a late chunk is as fast as the first one.
  memoize
  def submissions
    scope = Submission.where(exercise_id: exercise.id).joins(:iteration)
    scope = scope.where(id: ...before_id) if before_id
    scope.includes(:track, :exercise, :solution).order(id: :desc).limit(BATCH_SIZE).to_a
  end

  BATCH_SIZE = 50
  private_constant :BATCH_SIZE
end

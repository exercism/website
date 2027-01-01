# Reruns one chunk of an exercise's submissions, newest first, then queues the
# next chunk. Only one chunk of an exercise runs at a time, so reruns of the
# same exercise never wait for each other's locks. Once a chunk comes back
# empty, every submission has been rerun, and FinishRerun takes over.
#
# Each chain has its own id. Starting the rerun again starts a new chain, and
# the old one stops at its next chunk, so a chain that was lost can always be
# restarted.
#
# A chunk that fails is retried as a whole. Each rerun changes nothing the
# second time, so a chunk can also run again after a restart.
class Submission::Representation::RerunBatch
  include Mandate

  queue_as :background

  initialize_with :exercise, :chain_id, before_id: nil

  def self.chain_key(exercise) = "exercise:#{exercise.id}:rerun_chain"
  CHAIN_EXPIRY = 7.days

  def call
    return if replaced?

    hold_chain!
    rerun_submissions!
    queue_next_step!
  rescue StandardError => e
    Sentry.capture_exception(e)

    raise
  end

  private
  def replaced?
    current = Rails.cache.read(self.class.chain_key(exercise))
    current.present? && current != chain_id
  end

  # While the chain runs, results mustn't schedule FinishRerun, because the
  # chain queues it once it reaches the end (see ScheduleFinishRerun).
  def hold_chain!
    Rails.cache.write(self.class.chain_key(exercise), chain_id, expires_in: CHAIN_EXPIRY)
    Rails.cache.write(Submission::Representation::ScheduleFinishRerun.cache_key(exercise), true, expires_in: 1.day)
  end

  def rerun_submissions!
    submissions.each { |submission| rerun!(submission) }
  end

  def rerun!(submission)
    Submission::Representation::Rerun.(submission)
  rescue *Submission::Representation::Rerun::SYSTEM_ERRORS
    raise
  rescue StandardError => e
    # One broken submission mustn't stop the rest of the exercise.
    Sentry.capture_exception(e, extra: { submission_id: submission.id })
  end

  def queue_next_step!
    return Submission::Representation::FinishRerun.defer(exercise) if submissions.empty?

    self.class.defer(exercise, chain_id, before_id: submissions.last.id)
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

class Submission::Representation::RerunBatch
  include Mandate

  queue_as :background

  initialize_with :submission_ids

  def call
    submissions.each { |submission| rerun!(submission) }
  end

  private
  def rerun!(submission)
    Submission::Representation::Rerun.(submission)
  rescue ActiveRecord::TransactionRollbackError, ActiveRecord::LockWaitTimeout
    Submission::Representation::Rerun.defer(submission)
  rescue StandardError => e
    # One broken submission mustn't stop the rest of the batch.
    Sentry.capture_exception(e)
  end

  def submissions
    Submission.where(id: submission_ids).includes(:track, :exercise, :solution).order(id: :desc)
  end
end

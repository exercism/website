# Sets a submission's representation status after a rerun. A rerun never queues an
# analysis, so a submission that has never been analysed would show as pending
# for ever if only its representation had finished. If neither has been queued,
# the submission counts as finished (see Submission#automated_feedback_pending?).
class Submission::Representation::SetRerunStatus
  include Mandate

  initialize_with :submission, :result

  def call
    return if submission.representation_status == status.to_s

    submission.update!(representation_status: status)
    ActiveRecord.after_all_transactions_commit { broadcast! }
  end

  private
  def broadcast!
    submission.broadcast!
    submission.iteration&.broadcast!
  end

  memoize
  def status
    return :not_queued if submission.analysis_not_queued? && submission.track.has_analyzer?

    result
  end
end

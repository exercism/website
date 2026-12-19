class Submission::Representation::ProcessResults
  include Mandate

  initialize_with :submission, :git_sha,
    :reason,
    :tooling_job_id, :ops_status,
    :ast, :ast_digest, :mapping,
    :representer_version, :exercise_version

  def call
    case reason
    when :update then handle_update!
    when :rerun then handle_rerun!
    else handle_create!
    end
  end

  # A rerun that hits a deadlock or a lock timeout is processed again in its own
  # job, which the job system retries if it happens again.
  class InBackground < self
    queue_as :background

    private
    def process_rerun_again!(error) = raise(error)
  end

  private
  attr_reader :exercise_representation, :submission_representation

  def handle_create!
    create_submission_representation!

    # If the website is slow to reply, the orchestrator tells us about the
    # same job again. If this job already has a representation, the first
    # delivery has dealt with it, so we stop here.
    return if repeated_job?

    begin
      # If we had an error then handle the error and leave
      return handle_ops_error! if submission_representation.ops_errored?

      # Otherwise, lets retrieve or create the version of this.
      create_exercise_representation!

      # If any bit of this fails, we should roll back the
      # whole thing and mark as exceptioned
      ActiveRecord::Base.transaction do
        handle_generated!
      end
    rescue StandardError => e
      raise unless Rails.env.production?

      # Alert sentry and mark as exceptioned
      Sentry.capture_exception(e)

      # Reload the record here to ensure # that it hasn't got
      # in a bad state in the transaction above.
      submission.reload.representation_exceptioned!
    end

    submission.broadcast!
    submission.iteration&.broadcast!
  end

  def handle_update!
    create_exercise_representation!
  end

  def handle_rerun!
    return process_rerun! if ops_status == 200 && ast_digest.present?

    Submission::Representation::ProcessFailedRerun.(submission, git_sha, :exceptioned)
  rescue ActiveRecord::TransactionRollbackError, ActiveRecord::LockWaitTimeout => e
    process_rerun_again!(e)
  end

  def process_rerun_again!(_error)
    Submission::Representation::ProcessResults::InBackground.defer(
      submission, git_sha,
      reason,
      tooling_job_id, ops_status,
      ast, ast_digest, mapping,
      representer_version, exercise_version
    )
  end

  def process_rerun!
    Submission::Representation::ProcessRerun.(
      submission, git_sha, tooling_job_id,
      ast, ast_digest, mapping,
      representer_version, exercise_version
    )
  rescue ActiveRecord::TransactionRollbackError, ActiveRecord::LockWaitTimeout
    raise
  rescue StandardError => e
    raise unless Rails.env.production?

    Sentry.capture_exception(e)
  end

  def create_submission_representation!
    @submission_representation = Submission::Representation::Create.(
      submission, tooling_job_id, ops_status,
      ast_digest, exercise_version
    )
  end

  def create_exercise_representation!
    @exercise_representation = Exercise::Representation::CreateOrUpdate.(
      submission,
      ast, ast_digest, mapping,
      representer_version, exercise_version,
      submission.created_at,
      git_sha
    )
  end

  def handle_ops_error!
    submission.representation_exceptioned!
  end

  def handle_generated!
    submission.representation_generated!
    create_notification!
  end

  def create_notification!
    return unless exercise_representation.has_feedback? # rubocop:disable Style/RedundantReturn

    # TODO: (Required) Create notification about the fact there
    # is a piece of automated feedback
  end

  # Representations are found by their content, so a repeat of the same job
  # finds its own row and never hits the unique tooling_job_id index, unlike
  # test runs and analyses. A new job can also find an earlier job's identical
  # row. We still process that job, because starting it set the submission's
  # status back to queued, and only processing sets it to generated again.
  def repeated_job?
    !submission_representation.previously_new_record? &&
      submission_representation.tooling_job_id == tooling_job_id
  end
end

class Submission::TestRun::Process
  include Mandate

  initialize_with :tooling_job

  def call
    # If the website is slow to reply, the orchestrator tells us about the
    # same job again. If this job already has a test run, the first delivery
    # has dealt with it, so we stop here.
    return unless test_run

    # Then all of the submethods here should
    # action within transaction setting the
    # status to be an error if it fails.
    begin
      if test_run.ops_errored?
        handle_ops_error!
      elsif test_run.passed?
        handle_pass!
      elsif test_run.failed?
        handle_fail!
      elsif test_run.errored?
        handle_error!
      else
        raise "Unknown status"
      end
    rescue StandardError => e
      # Alert sentry and mark as exceptioned
      Sentry.capture_exception(e)
      update_status!(:exceptioned)
    end

    broadcast!
  end

  private
  delegate :solution, :exercise, to: :submission

  # This goes in its own transaction, because we want to record it whatever
  # happens. It returns nil if this job already has a test run. That also
  # covers two deliveries running at the same time, as only one of them can
  # insert it.
  memoize
  def test_run
    submission.test_runs.create!(
      tooling_job_id: tooling_job.id,
      ops_status: tooling_job.execution_status.to_i,
      raw_results: results,
      git_sha:,
      git_important_files_hash:
    )
  rescue ActiveRecord::RecordNotUnique
    nil
  end

  def handle_ops_error!
    update_status!(:exceptioned)
  end

  def handle_pass!
    update_status!(:passed)
  end

  def handle_fail!
    update_status!(:failed)
    cancel_other_services!
  end

  def handle_error!
    update_status!(:errored)
    cancel_other_services!
  end

  def cancel_other_services!
    return unless submission_test_run?

    ToolingJob::Cancel.(submission.uuid, :analyzer)
    ToolingJob::Cancel.(submission.uuid, :representer)
  end

  def update_status!(status)
    update_submission_status!(status)
    update_solution_status!
  end

  def update_submission_status!(status)
    # If this is not relevant to the submission, leave it alone
    return unless submission_test_run?

    submission.with_lock do
      return if submission.tests_cancelled?

      submission.send("tests_#{status}!")

      representation = submission.exercise_representation
      Exercise::Representation::UpdateNumSubmissions.defer(representation) if representation
    end
  end

  def update_solution_status!
    # All the logic about whether we should do this etc is encapsulated
    # into the two downstream commands, so we can just proxy to them and
    # leave them to work it all out.
    Solution::SyncPublishedIterationHeadTestsStatus.(solution)
    Solution::SyncLatestIterationHeadTestsStatus.(solution)
  end

  def broadcast!
    return unless submission_test_run?

    # Work through and process the test run
    # then before broadcasting, check whether it's been
    # cancelled, and update it if so.
    # This whole bit is very racey so the order is very
    # important to consider.
    if submission.tests_cancelled?
      test_run.update!(status: "cancelled")
      return
    end

    submission.broadcast!
    submission.iteration&.broadcast!
    test_run.broadcast!
  end

  memoize
  def results
    return {} if tooling_job.execution_output.nil?

    results_json = tooling_job.execution_output['results.json']&.scrub
    return {} if results_json.blank?

    res = JSON.parse(results_json)
    res.is_a?(Hash) ? res.symbolize_keys : {}
  rescue JSON::ParserError
    {}
  rescue StandardError => e
    Sentry.capture_exception(e)
    {}
  end

  memoize
  def submission
    Submission.find_by!(uuid: tooling_job.submission_uuid)
  end

  # This method determines whether this test run is actually
  # relevant to this submission, or if we've just run other tests against
  # this submission.
  memoize
  def submission_test_run?
    submission.git_sha == git_sha
  end

  memoize
  def git_sha
    tooling_job.source["exercise_git_sha"]
  end

  # Jobs queued before we started recording the hash have none,
  # so the test run works it out for itself.
  memoize
  def git_important_files_hash
    tooling_job.to_h[:context].to_h.with_indifferent_access[:git_important_files_hash]
  end
end

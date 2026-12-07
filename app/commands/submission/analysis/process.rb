class Submission::Analysis::Process
  include Mandate

  initialize_with :tooling_job

  def call
    # Firstly create a record for debugging and to give
    # us some basis of the next set of decisions etc.
    analysis = create_analysis!

    # If the website is slow to reply, the orchestrator tells us about the
    # same job again. If this job already has an analysis, the first delivery
    # has dealt with it, so we stop here.
    return unless analysis.previously_new_record?

    begin
      # If any bit of this fails, we should roll back the
      # whole thing and mark as exceptioned
      ActiveRecord::Base.transaction do
        if analysis.ops_errored?
          handle_ops_error!
        else
          handle_completed!
        end
      end
    rescue StandardError
      # Reload the record here to ensure # that it hasn't got
      # in a bad state in the transaction above.
      submission.reload.analysis_exceptioned!
    end

    submission.broadcast!
    submission.iteration&.broadcast!
  end

  private
  # If two deliveries of a job arrive together, only one of them can create
  # the analysis. The other gets the existing analysis back.
  def create_analysis!
    Submission::Analysis.create_or_find_by!(tooling_job_id: tooling_job.id) do |analysis|
      analysis.submission = submission
      analysis.ops_status = ops_status
      analysis.data = data
      analysis.tags_data = tags_data
    end
  end

  def ops_status = tooling_job.execution_status.to_i
  def ops_errored? = ops_status != 200

  def handle_ops_error!
    submission.analysis_exceptioned!
  end

  def handle_completed!
    submission.analysis_completed!
    submission.update!(tags:)
    Submission::LinkToMatchingApproach.(submission)
  end

  memoize
  def submission
    Submission.find_by!(uuid: tooling_job.submission_uuid)
  end

  memoize
  def data
    return {} if ops_errored?

    res = JSON.parse(tooling_job.execution_output['analysis.json'])
    res.is_a?(Hash) ? res.symbolize_keys : {}
  rescue JSON::ParserError
    {}
  rescue StandardError => e
    Sentry.capture_exception(e)
    {}
  end

  memoize
  def tags_data
    return {} if ops_errored?

    tags_json = tooling_job.execution_output['tags.json']
    return {} if tags_json&.scrub.blank?

    res = JSON.parse(tags_json)
    res.is_a?(Hash) ? res.symbolize_keys : {}
  rescue JSON::ParserError
    {}
  rescue StandardError => e
    Sentry.capture_exception(e)
    {}
  end

  memoize
  def tags = tags_data[:tags]
end

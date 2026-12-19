class Submission::Representation::Generate
  include Mandate

  queue_as :solution_processing

  initialize_with :submission, :git_sha, reason: nil, retries_count: 0

  MAX_RETRIES = 3
  RosettaTemporarilyUnavailable = Class.new(StandardError)

  def call
    return mark_unrepresentable! unless output["representation"]

    process_results!(200, output["representation"], output["mapping"].symbolize_keys, output["version"])
  rescue RestClient::BadGateway, RestClient::ServiceUnavailable, RestClient::GatewayTimeout,
         RestClient::Exceptions::Timeout
    retry_later!
  rescue RestClient::ExceptionWithResponse => e
    # Rosetta rejected the request, so sending it again would fail the same way.
    Sentry.capture_exception(e)
    mark_errored!
  end

  # Reruns of a whole exercise or track can queue thousands of jobs.
  # This stops them from holding up new submissions.
  class InBackground < self
    queue_as :background
  end

  private
  def mark_unrepresentable!
    return if leave_submission_alone?

    submission.representation_unrepresentable!
    submission.broadcast!
    submission.iteration&.broadcast!
  end

  def retry_later!
    if retries_count >= MAX_RETRIES
      mark_errored!

      # This error is manually ignored on Sentry unless it escalates
      raise RosettaTemporarilyUnavailable
    end

    self.class.defer(submission, git_sha, reason:, retries_count: retries_count + 1, wait: rand(30..90))
  end

  def mark_errored!
    return if update?

    process_results!(500, nil, {}, nil)
  end

  def process_results!(ops_status, ast, mapping, representer_version)
    Submission::Representation::ProcessResults.(
      submission, git_sha,
      reason,
      "rosetta-#{SecureRandom.compact_uuid}", ops_status,
      ast, Submission::Representation.digest_ast(ast), mapping,
      representer_version, exercise_repo.representer_version
    )
  end

  memoize
  def output
    return {} if solution_files.empty?

    Rosetta::GenerateOutput.(submission, "representation", solution_files, {})
  end

  # An update reruns an old submission to update the exercise's
  # representation, so it leaves the submission itself alone.
  def update? = reason == :update

  # ProcessResults makes the same check for a failed rerun.
  def leave_submission_alone?
    return !submission.reload.needs_representation?(git_sha) if reason == :rerun

    update?
  end

  memoize
  def solution_files = submission.valid_files(exercise_repo).to_h { |file| [file.filename, file.content] }

  memoize
  def exercise_repo = Git::Exercise.for_submission(submission, git_sha:)
end

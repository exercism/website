class Submission::Representation::Init
  include Mandate

  # - submission: represents a submission, which shows as queued until it's done.
  # - exercise: only updates the exercise's representations.
  # - rerun: represents a submission again. The submission stays exactly as it is
  #   until there's a new representation, and if the run fails.
  TYPES = %i[submission exercise rerun].freeze
  private_constant :TYPES

  def initialize(submission, type: :submission, git_sha: nil, run_in_background: false)
    raise unless TYPES.include?(type)

    @submission = submission
    @type = type.to_sym
    @git_sha = git_sha || submission.git_sha
    @run_in_background = !!run_in_background
  end

  def call
    queue_job!.tap do
      update_status!
    end
  end

  private
  attr_reader :submission, :type, :git_sha, :run_in_background

  def queue_job!
    return generate_basic! unless track.has_representer?

    ToolingJob::Create.(
      submission,
      :representer,
      git_sha:,
      run_in_background:,
      context:
    )
  end

  def generate_basic!
    # Reruns are already inside a background job, so they run straight away.
    # Queueing a job for every iteration of a track would use too much memory.
    return Submission::Representation::GenerateBasic.(submission, git_sha:, reason: :rerun) if type == :rerun

    Submission::Representation::GenerateBasic.defer(submission)
  end

  delegate :track, to: :submission

  def update_status!
    return unless type == :submission

    submission.representation_queued!
  end

  def context
    case type
    when :exercise then { reason: :update }
    when :rerun then { reason: :rerun }
    else {}
    end
  end
end

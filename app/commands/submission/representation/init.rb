class Submission::Representation::Init
  include Mandate

  # These tracks get their representations from Rosetta. Every other track uses
  # its own representer, or the basic one if it doesn't have one.
  ROSETTA_TRACK_SLUGS = %w[zig].freeze

  def initialize(submission, type: :submission, git_sha: nil, run_in_background: false)
    raise unless %i[submission exercise].include?(type)

    @submission = submission
    @type = type.to_sym
    @git_sha = git_sha || submission.git_sha
    @run_in_background = !!run_in_background
  end

  def call
    return generate_with_rosetta! if track.rosetta_representations?

    queue_job!.tap do
      update_status!
    end
  end

  private
  attr_reader :submission, :type, :git_sha, :run_in_background

  def queue_job!
    return Submission::Representation::GenerateBasic.defer(submission) unless track.has_representer?

    ToolingJob::Create.(
      submission,
      :representer,
      git_sha:,
      run_in_background:,
      context:
    )
  end

  def generate_with_rosetta!
    job = run_in_background ? Submission::Representation::Generate::InBackground : Submission::Representation::Generate

    # The job sets the status too, so it has to be queued after this.
    update_status!

    job.defer(submission, git_sha, reason: context[:reason])
  end

  delegate :track, to: :submission

  def update_status!
    return if type == :exercise

    submission.representation_queued!
  end

  def context
    type == :exercise ? { reason: :update } : {}
  end
end

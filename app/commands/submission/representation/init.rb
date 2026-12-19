class Submission::Representation::Init
  include Mandate

  # These tracks get their representations from Rosetta. Every other track uses
  # its own representer, or the basic one if it doesn't have one.
  ROSETTA_TRACK_SLUGS = %w[
    8th abap arm64-assembly arturo awk ballerina bash batch c cairo cfml cobol coffeescript d
    dart delphi dyalog-apl emacs-lisp erlang euphoria factor fortran free-pascal futhark gleam
    groovy haskell idris j jq julia kotlin lean lfe lua mips moonscript nim objective-c ocaml
    odin perl5 pharo-smalltalk powershell prolog purescript pyret r racket reasonml red
    rescript roc scala scheme sml sqlite swift tcl uiua unison vbnet vimscript vlang
    x86-64-assembly yamlscript zig
  ].freeze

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
    return generate_with_rosetta! if track.rosetta_representations?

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
    return Submission::Representation::GenerateBasic.(submission, git_sha:, reason: :rerun) if rerun?

    Submission::Representation::GenerateBasic.defer(submission)
  end

  def generate_with_rosetta!
    job = run_in_background ? Submission::Representation::Generate::InBackground : Submission::Representation::Generate
    return job.(submission, git_sha, reason: :rerun) if rerun?

    # The job sets the status too, so it has to be queued after this.
    update_status!

    job.defer(submission, git_sha, reason: context[:reason])
  end

  # Reruns are already inside a background job, so unless the track has its own
  # representer, they run straight away. Queueing a job for every iteration of
  # a track would use too much memory.
  def rerun? = type == :rerun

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

class Submission::Representation::Rerun
  include Mandate

  queue_as :background

  initialize_with :submission

  def call
    git_shas.each do |git_sha|
      Submission::Representation::Init.(submission, type: :rerun, git_sha:, run_in_background: true)
    end
  end

  private
  delegate :exercise, to: :submission

  # The submission's own exercise version decides its group. When an exercise
  # gets a new version, we also represent its older submissions against that
  # version, and mentors can give feedback there. That feedback needs a second run.
  memoize
  def git_shas
    return [submission.git_sha] unless feedback_on_newer_version?

    [submission.git_sha, exercise.git_sha]
  end

  def feedback_on_newer_version?
    return false if exercise.representer_version == 1
    return false if submission.git_sha == exercise.git_sha
    return false if Git::Exercise.for_submission(submission).representer_version == exercise.representer_version

    Exercise::Representation::FindFeedbackSource.(submission, exercise.representer_version).present?
  end
end

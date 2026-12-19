# Moves a submission to the representation that its rerun produced. This runs
# for every iteration of a track, so its work mustn't grow with the size of the
# representation, and it mustn't trigger anything for other submissions.
class Submission::Representation::ProcessRerun
  include Mandate

  initialize_with :submission, :git_sha, :tooling_job_id,
    :ast, :ast_digest, :mapping,
    :representer_version, :exercise_version

  def call
    submission.with_lock do
      create_exercise_representation!
      update_last_submitted_at!
      link_submission!
      update_status!
    end

    update_iteration_status!
    update_published_representation!
    recache!
    broadcast!
  end

  private
  attr_reader :representation

  delegate :solution, to: :submission

  def create_exercise_representation!
    @representation = Exercise::Representation::FindOrCreate.(
      submission, ast, ast_digest, mapping, representer_version, exercise_version, submission.created_at
    )
    @needs_recache = representation.id_previously_changed?

    Exercise::Representation::CarryOverFeedback.(representation, submission)
  end

  def update_last_submitted_at!
    return if representation.last_submitted_at >= submission.created_at

    representation.update!(last_submitted_at: submission.created_at)
  end

  # This makes a new link even if an older one has the same digest, because the
  # submission's newest link decides its representation.
  def link_submission!
    return unless submissions_own_version?
    return if newest_link&.ast_digest == ast_digest
    return if Submission::Representation.exists?(tooling_job_id:)

    Submission::Representation.create!(
      submission:, tooling_job_id:, ast_digest:,
      ops_status: 200,
      exercise_representer_version: exercise_version,
      mentored_by_id: newest_link&.mentored_by_id
    )
    @submission_moved = true
    @needs_recache = true

    Submission::Representation::UpdateMentor.defer(submission) unless newest_link
  end

  def update_status!
    return unless submissions_own_version?
    return if submission.representation_generated?

    submission.representation_generated!
    @status_changed = true
  end

  def update_iteration_status!
    return unless @submission_moved && submission.iteration

    solution.update_iteration_status!
  end

  def update_published_representation!
    return unless solution.latest_published_iteration_submission == submission

    old_representation = solution.published_exercise_representation
    new_representation = submission.exercise_representation
    return if old_representation == new_representation

    # Solution's callbacks queue a run of its tests, so this skips them.
    solution.update_column(:published_exercise_representation_id, new_representation&.id)

    [old_representation, new_representation].compact.each do |changed_representation|
      Exercise::Representation::ScheduleRecache.(changed_representation)
    end
  end

  def recache!
    return unless @needs_recache

    Exercise::Representation::ScheduleRecache.(representation)
  end

  def broadcast!
    return unless @status_changed

    submission.broadcast!
    submission.iteration&.broadcast!
  end

  memoize
  def newest_link
    Submission::Representation.where(submission:, exercise_representer_version: exercise_version).order(:id).last
  end

  # False for the run against a newer exercise version (see Rerun), and if the
  # submission moved to another version while its rerun was waiting.
  def submissions_own_version? = git_sha == submission.git_sha
end

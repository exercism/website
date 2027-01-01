# Moves a submission to the representation that its rerun produced. It only
# changes the submission's own rows, and creates the representation if it's new.
# FinishRerun then moves the exercise's published solutions and recaches its
# representations.
class Submission::Representation::ProcessRerun
  include Mandate

  initialize_with :submission, :tooling_job_id, :ast, :ast_digest, :mapping, :representer_version, :exercise_version

  def call
    create_exercise_representation!
    update_last_submitted_at!
    link_submission!
    update_status!
    update_iteration_status!
  end

  private
  attr_reader :representation

  def create_exercise_representation!
    @representation = Exercise::Representation::FindOrCreate.(
      submission, ast, ast_digest, mapping, representer_version, exercise_version, submission.created_at
    )

    Exercise::Representation::CarryOverFeedback.(representation, submission)
  end

  def update_last_submitted_at!
    return if representation.last_submitted_at >= submission.created_at

    representation.update_column(:last_submitted_at, submission.created_at)
  end

  # This makes a new link even if an older one has the same digest, because the
  # submission's newest link decides its representation.
  def link_submission!
    return if newest_link&.ast_digest == ast_digest

    Submission::Representation.create!(
      submission:, tooling_job_id:, ast_digest:,
      ops_status: 200,
      exercise_representer_version: exercise_version,
      mentored_by_id: newest_link&.mentored_by_id
    )
    @submission_moved = true

    Submission::Representation::UpdateMentor.defer(submission) unless newest_link
  end

  def update_status!
    return if submission.representation_generated?

    Submission::Representation::SetRerunStatus.(submission, :generated)
  end

  def update_iteration_status!
    return unless @submission_moved && submission.iteration

    submission.solution.update_iteration_status!
  end

  memoize
  def newest_link
    Submission::Representation.where(submission:, exercise_representer_version: exercise_version).order(:id).last
  end
end

# Moves a submission to the representation that its rerun produced. This runs
# for every iteration of a track, so it only changes the submission's own rows,
# and creates the representation if it's new. FinishRerun then moves published
# solutions and recaches the exercise's representations, once for the exercise.
class Submission::Representation::ProcessRerun
  include Mandate

  initialize_with :submission, :git_sha, :tooling_job_id,
    :ast, :ast_digest, :mapping,
    :representer_version, :exercise_version

  def call
    with_submission_locked do
      create_exercise_representation!
      update_last_submitted_at!
      link_submission!
      update_status!
    end

    update_iteration_status!
    schedule_finish!
  end

  private
  attr_reader :representation

  delegate :solution, to: :submission

  # Locking reloads the submission, which would drop the records preloaded with
  # it, and each would then be read again.
  def with_submission_locked(&)
    preloaded = PRELOADED.select { |name| submission.association(name).loaded? }.
      index_with { |name| submission.association(name).target }

    submission.with_no_key_lock do
      preloaded.each { |name, record| submission.association(name).target = record }
      yield
    end
  end

  def create_exercise_representation!
    @representation = Exercise::Representation::FindOrCreate.(
      submission, ast, ast_digest, mapping, representer_version, exercise_version, submission.created_at
    )
    @representation_created = representation.id_previously_changed?

    Exercise::Representation::CarryOverFeedback.(representation, submission)
  end

  def update_last_submitted_at!
    return if representation.last_submitted_at >= submission.created_at

    Exercise::Representation.where(id: representation.id, last_submitted_at: ...submission.created_at).
      update_all(last_submitted_at: submission.created_at)
  end

  # This makes a new link even if an older one has the same digest, because the
  # submission's newest link decides its representation. A repeat of the same
  # tooling job finds its link already there.
  def link_submission!
    return unless submissions_own_version?
    return if newest_link&.ast_digest == ast_digest

    @submission_moved = Submission::Representation.insert_all(
      [{
        submission_id: submission.id, track_id: submission.track_id, tooling_job_id:, ast_digest:,
        exercise_id_and_ast_digest_idx_cache: "#{submission.exercise_id}|#{ast_digest}",
        ops_status: 200, exercise_representer_version: exercise_version, mentored_by_id: newest_link&.mentored_by_id
      }],
      unique_by: :tooling_job_id, returning: :id
    ).any?

    Submission::Representation::UpdateMentor.defer(submission) if @submission_moved && !newest_link
  end

  def update_status!
    return unless submissions_own_version?
    return if submission.representation_generated?

    Submission::Representation::SetRerunStatus.(submission, :generated)
  end

  def update_iteration_status!
    return unless @submission_moved && submission.iteration

    solution.update_iteration_status!
  end

  def schedule_finish!
    return unless @submission_moved || @representation_created

    Submission::Representation::ScheduleFinishRerun.(submission.exercise)
  end

  memoize
  def newest_link
    Submission::Representation.where(submission:, exercise_representer_version: exercise_version).order(:id).last
  end

  # False for the run against a newer exercise version (see Rerun), and if the
  # submission moved to another version while its rerun was waiting.
  def submissions_own_version? = git_sha == submission.git_sha

  PRELOADED = %i[track exercise solution].freeze
  private_constant :PRELOADED
end

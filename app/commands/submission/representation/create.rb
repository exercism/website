class Submission::Representation::Create
  include Mandate

  initialize_with :submission, :tooling_job_id, :ops_status, :ast_digest, :exercise_representer_version

  def call
    return newest_representation if already_newest?

    # A repeat of the same job finds the representation that the job created.
    representation = Submission::Representation.find_create_or_find_by!(tooling_job_id:) do |sr|
      sr.submission = submission
      sr.ops_status = ops_status
      sr.ast_digest = ast_digest
      sr.exercise_representer_version = exercise_representer_version
    end

    if representation.id_previously_changed?
      Submission::Representation::UpdateMentor.defer(submission)

      # This is unncessarily most of the time, but should result in a noop downstream if so.
      # We're waiting 10 seconds just to ensure the exercise representation is saved too.
      Solution::UpdatePublishedExerciseRepresentation.defer(submission.solution, wait: 10)
    end

    representation
  end

  private
  # The submission's newest representation decides its group, so an older one
  # with the same result can't be used again.
  def already_newest?
    newest_representation&.ops_status == ops_status && newest_representation.ast_digest == ast_digest
  end

  memoize
  def newest_representation
    Submission::Representation.where(submission:, exercise_representer_version:).order(:id).last
  end
end

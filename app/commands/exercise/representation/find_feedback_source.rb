# Finds the newest representation with feedback, live or draft, that a submission
# has had on an exercise version, whatever the representer version.
class Exercise::Representation::FindFeedbackSource
  include Mandate

  initialize_with :submission, :exercise_version, new_representation: nil

  def call
    Exercise::Representation.where(exercise_version:).
      merge(candidates).
      order(id: :desc).
      find { |candidate| usable?(candidate) }
  end

  private
  def usable?(candidate)
    return false if candidate == new_representation

    candidate.has_feedback? || candidate.has_draft_feedback?
  end

  # A run against a newer exercise version isn't linked to the submission, so
  # the submission can be the source of a representation it has no link to.
  def candidates
    Exercise::Representation.where(exercise_id_and_ast_digest_idx_cache: digest_keys).
      or(Exercise::Representation.where(source_submission: submission))
  end

  def digest_keys
    digests = Submission::Representation.where(submission:).distinct.pluck(:ast_digest)
    [new_representation&.ast_digest, *digests].compact_blank.uniq.map { |digest| "#{submission.exercise_id}|#{digest}" }
  end
end

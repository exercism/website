class Exercise::Representation::CreateOrUpdate
  include Mandate

  initialize_with :submission, :ast, :ast_digest, :mapping, :representer_version, :exercise_version, :last_submitted_at, :git_sha

  def call
    # First cache the old representation
    @old_representation = Exercise::Representation.where(source_submission: submission).last

    @representation = Exercise::Representation.find_create_or_find_by!(
      exercise:, ast_digest:, representer_version:, exercise_version:
    ) do |rep|
      rep.source_submission = submission
      rep.ast = ast
      rep.mapping = mapping
      rep.last_submitted_at = last_submitted_at

      # The column defaults to 1. UpdateNumSubmissions treats a positive
      # count as proof that a submission has passed, so a new representation
      # has to start at 0 until it has one.
      rep.num_submissions = 0
    end

    Exercise::Representation::Recache.(representation, last_submitted_at:)

    # Copy the old feedback and trigger runs whenever the representation differs from the old one,
    # including when another submission created it first. Reruns move submissions off the old
    # representation, so repeated calls find nothing left to rerun and stop.
    if old_representation && representation != old_representation
      update_feedback!
      trigger_reruns!
    end

    representation
  end

  private
  attr_reader :representation, :old_representation

  delegate :exercise, to: :submission

  def update_feedback!
    return unless old_representation&.has_feedback?

    # Don't overriden new feedback if it's been given (I don't think
    # this can ever occur but it's just a guard in case of some weirdness)
    return if representation.has_feedback?

    # Feedback is given on a solution, not on a representation, so a new
    # representer version keeps the live feedback. A new exercise version
    # means the exercise itself changed, so we can't guarantee the feedback
    # is still appropriate and only save it as a draft.
    return add_draft_feedback! if representation.exercise_version != old_representation.exercise_version

    representation.update!(
      feedback_author: old_representation.feedback_author,
      feedback_markdown: old_representation.feedback_markdown,
      feedback_type: old_representation.feedback_type
    )
  end

  def add_draft_feedback!
    representation.update!(
      draft_feedback_markdown: old_representation.feedback_markdown,
      draft_feedback_type: old_representation.feedback_type
    )
  end

  def trigger_reruns!
    Exercise::Representation::TriggerReruns.defer(old_representation, git_sha)
  end
end

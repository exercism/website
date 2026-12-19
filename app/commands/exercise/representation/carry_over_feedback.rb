# Copies feedback to a representation from the submission's earlier ones. Live
# feedback stays live and a draft stays a draft. Live feedback can join a draft,
# but nothing that's already there is overwritten.
class Exercise::Representation::CarryOverFeedback
  include Mandate

  initialize_with :representation, :submission

  def call
    return if representation.has_feedback?
    return unless feedback_source

    # Another job or a mentor can have added feedback since the check above.
    representation.with_no_key_lock do
      copy_feedback!
      copy_draft_feedback!
    end
  end

  private
  def copy_feedback!
    return unless feedback_source.has_feedback?
    return if representation.has_feedback?

    representation.update!(
      feedback_author: feedback_source.feedback_author,
      feedback_editor: feedback_source.feedback_editor,
      feedback_markdown: feedback_source.feedback_markdown,
      feedback_type: feedback_source.feedback_type,
      feedback_added_at: feedback_source.feedback_added_at
    )
  end

  def copy_draft_feedback!
    return if representation.has_feedback? || representation.has_draft_feedback?

    representation.update!(
      draft_feedback_markdown: feedback_source.draft_feedback_markdown,
      draft_feedback_type: feedback_source.draft_feedback_type
    )
  end

  memoize
  def feedback_source
    Exercise::Representation::FindFeedbackSource.(
      submission, representation.exercise_version, new_representation: representation
    )
  end
end

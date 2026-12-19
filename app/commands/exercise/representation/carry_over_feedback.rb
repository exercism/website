class Exercise::Representation::CarryOverFeedback
  include Mandate

  initialize_with :representation, :submission

  def call
    return if representation.has_feedback?
    return unless feedback_source

    copy_feedback!
  end

  private
  def copy_feedback!
    representation.with_lock do
      # Another job or a mentor can have added feedback since the check above.
      next if representation.has_feedback?

      representation.update!(
        feedback_author: feedback_source.feedback_author,
        feedback_editor: feedback_source.feedback_editor,
        feedback_markdown: feedback_source.feedback_markdown,
        feedback_type: feedback_source.feedback_type,
        feedback_added_at: feedback_source.feedback_added_at
      )
    end
  end

  memoize
  def feedback_source
    Exercise::Representation::FindFeedbackSource.(
      submission, representation.exercise_version, ast_digest: representation.ast_digest
    )
  end
end

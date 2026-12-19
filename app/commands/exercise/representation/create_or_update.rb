class Exercise::Representation::CreateOrUpdate
  include Mandate

  initialize_with :submission, :ast, :ast_digest, :mapping, :representer_version, :exercise_version, :last_submitted_at, :git_sha

  def call
    # First cache the old representation
    @old_representation = Exercise::Representation.where(source_submission: submission).last

    create_representation!

    Exercise::Representation::Recache.(representation, last_submitted_at:)

    # Now save the old feedback as a draft if needed, and trigger runs if we've
    # created a new representation that's different from the old one
    if representation_is_new? && old_representation && representation != old_representation
      update_draft_feedback!
      trigger_reruns!
    end

    representation
  end

  private
  attr_reader :representation, :old_representation

  def representation_is_new? = @representation_is_new

  # Students with an older representation of the same code see the new one as
  # soon as it exists, so its feedback has to arrive at the same moment.
  def create_representation!
    ActiveRecord::Base.transaction do
      @representation = Exercise::Representation::FindOrCreate.(
        submission, ast, ast_digest, mapping, representer_version, exercise_version, last_submitted_at
      )

      # Do this straight away, as saving the representation again resets it
      @representation_is_new = representation.id_previously_changed?

      Exercise::Representation::CarryOverFeedback.(representation, submission) if representation_is_new?
    end
  end

  def update_draft_feedback!
    return unless old_representation&.has_feedback?

    # Don't overriden new feedback if it's been given (I don't think
    # this can ever occur but it's just a guard in case of some weirdness)
    return if representation.has_feedback? || representation.has_draft_feedback?

    # CarryOverFeedback handles feedback on the same exercise version.
    # A new exercise version means the exercise itself changed, so we can't
    # guarantee the feedback is still appropriate and only save it as a draft.
    return if representation.exercise_version == old_representation.exercise_version

    representation.update!(
      draft_feedback_markdown: old_representation.feedback_markdown,
      draft_feedback_type: old_representation.feedback_type
    )
  end

  def trigger_reruns!
    return if only_representer_version_changed?

    Exercise::Representation::TriggerReruns.defer(old_representation, git_sha)
  end

  # Submission::Representation::RerunForTrack reruns every submission after a
  # representer change, so they mustn't trigger reruns of each other as well.
  def only_representer_version_changed?
    representation.exercise_version == old_representation.exercise_version &&
      representation.representer_version != old_representation.representer_version
  end
end

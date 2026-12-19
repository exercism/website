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

    # Do this straight away before anything else, as Recache saves the representation again
    @representation_is_new = representation.id_previously_changed?

    Exercise::Representation::Recache.(representation, last_submitted_at:)

    # Representation jobs can finish out of order, so a run for an old exercise_version can
    # arrive after a run for a new exercise_version created its representation. That late run
    # must not copy feedback or trigger reruns, so an existing representation only qualifies
    # when its exercise_version matches the old one. After a representer change that is the
    # normal case: a new submission can create the new representation before the rerun of
    # the old representation's source submission reaches it, and the feedback still has to be copied.
    if old_representation && representations_differ? && (representation_is_new? || exercise_unchanged?)
      feedback_copied = update_feedback!

      # A rerun doesn't remove a submission from the old representation, so the next
      # rerun of the old representation includes it again. For an existing representation,
      # we only continue if we've just copied feedback to it. That happens at most once,
      # so the reruns can't keep queueing each other.
      trigger_reruns! if representation_is_new? || feedback_copied
    end

    representation
  end

  private
  attr_reader :representation, :old_representation

  delegate :exercise, to: :submission

  def representation_is_new? = @representation_is_new

  def representations_differ? = representation != old_representation

  def exercise_unchanged? = representation.exercise_version == old_representation.exercise_version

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

class Exercise::Representation::SubmitFeedback
  include Mandate

  initialize_with :mentor, :representation, :feedback_markdown, :feedback_type

  def call
    return edit_feedback! if representation.has_feedback?
    return submit_another_mentors_draft! if draft_by_another_mentor?

    add_feedback!
  end

  private
  def edit_feedback!
    representation.update(feedback_markdown:, feedback_type:, feedback_editor: mentor)
    award_reputation_token!(:automation_feedback_editor) unless mentor_is_author?
    representation
  end

  def submit_another_mentors_draft!
    representation.update(
      feedback_markdown:, feedback_type:,
      feedback_author: representation.draft_feedback_author, feedback_editor: mentor,
      feedback_added_at: Time.now.utc
    )
    award_reputation_token!(:automation_feedback_editor)
    send_notifications!
    representation
  end

  def add_feedback!
    representation.update(feedback_markdown:, feedback_type:, feedback_author: mentor, feedback_added_at: Time.now.utc)
    award_reputation_token!(:automation_feedback_author)
    send_notifications!
    representation
  end

  def award_reputation_token!(token_type)
    User::ReputationToken::Create.defer(mentor, token_type, representation:)
  end

  def send_notifications!
    Exercise::Representation::SendNewFeedbackNotifications.defer(representation)
  end

  def draft_by_another_mentor?
    representation.draft_feedback_author.present? && representation.draft_feedback_author != mentor
  end

  def mentor_is_author? = mentor == representation.feedback_author
end

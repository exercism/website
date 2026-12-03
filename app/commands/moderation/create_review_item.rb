# The text is a copy of the content as it was when flagged. A record's own text is used if none is given.
class Moderation::CreateReviewItem
  include Mandate

  initialize_with :subject, :user, :cause, text: nil

  def call
    ModerationItem.create!(
      subject:,
      user:,
      source: cause.source,
      reporter: cause.reporter,
      reason: cause.reason,
      flagged_question: cause.flagged_question&.to_s,
      content_snapshot: text || (subject.moderation_text if subject.respond_to?(:moderation_text))
    )
  end
end

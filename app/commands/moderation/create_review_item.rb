class Moderation::CreateReviewItem
  include Mandate

  initialize_with :subject, :user, :source, reason: nil, reporter: nil, flagged_question: nil, text: nil

  def call
    ModerationItem.create!(
      subject:,
      user:,
      source:,
      reporter:,
      reason:,
      flagged_question: flagged_question&.to_s,
      content_snapshot: text || (subject.moderation_text if subject.respond_to?(:moderation_text))
    )
  end
end

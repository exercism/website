# The text is a copy of the content as it was when flagged. A record's own text is used if none is given.
# The record is the saved model that caused the item. A mentor's first reply is flagged before it is saved, so it has none.
class Moderation::CreateReviewItem
  include Mandate

  initialize_with :subject, :user, :cause, text: nil, record: nil, context: nil

  def call
    ModerationItem.create!(
      subject:,
      user:,
      record:,
      source: cause.source,
      reporter: cause.reporter,
      reason: cause.reason,
      flagged_question: cause.flagged_question&.to_s,
      score: cause.score,
      content_snapshot: text || record&.moderation_text,
      context: context || record&.moderation_context,
      state:
    ).tap { notify_moderators! }
  end

  private
  def state = user.disabled? && subject != user ? :author_disabled : :open
  def notify_moderators! = Moderation::NotifyModerators.()
end

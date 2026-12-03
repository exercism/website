# Jev, reports and the system all use this command to ask a moderator to look at some content.
# The content can be a saved record or a string. If Jev flags a mentor's first post,
# no record exists, so the caller passes the text and its author.
#
# The author's trust level decides what happens:
# - If the author is untrusted, they go into purgatory. If Jev flagged a record, the record is flagged too.
# - If the author is maturing, the record is flagged. A string has no record, so the author gets an item instead.
# - If the author is trusted, the record stays visible, and a moderator gets an item to review.
class Moderation::Flag
  include Mandate

  initialize_with :content, author: nil, source: :system, reason: nil, reporter: nil, flagged_question: nil

  def call
    raise ArgumentError, "A string needs an author" if content.is_a?(String) && @author.nil?
    return if record? && !content.open_to_flagging?

    case author.moderation_flag_outcome
    when :purgatory then purgatory!
    when :flag_content then record? ? flag_content! : create_author_review_item!
    when :review_only then record? ? create_content_review_item! : create_author_review_item!
    end
  end

  private
  # Purgatory already shows all the author's content as pending, so a report doesn't flag the record.
  # If Jev flagged a record, we flag it as well, so the moderator can see which post caused it.
  def purgatory!
    flag_content! if record? && !report?
    Moderation::FlagUser.(author, source:, reason:, reporter:, flagged_question:, text: (text unless record? && !report?))
  end

  def flag_content!
    Moderation::FlagContent.(content, source:, reason:, reporter:, flagged_question:)
  end

  def create_content_review_item! = Moderation::CreateReviewItem.(content, author, source, reason:, reporter:, flagged_question:)

  def create_author_review_item! = Moderation::CreateReviewItem.(author, author, source, reason:, reporter:, flagged_question:, text:)

  def text = record? ? content.moderation_text : content

  def record? = !content.is_a?(String)

  def report? = source.to_s == "report"

  memoize
  def author = @author || content.moderation_author
end

# Jev and reports use this command to ask a moderator to look at some content.
# The content is the text. If the text is already saved, the caller also passes its record.
# The cause is a Jev result or a Moderation::Report, and says why the content needs a moderator.
#
# The author's trust level decides what happens:
# - If the author is untrusted, they go into purgatory. If Jev flagged a record, the record is flagged too.
# - If the author is maturing, the record is flagged. Without a record, the author gets a review item instead.
# - If the author is trusted, the record stays visible, and a moderator gets a review item.
#
# It returns the status the content should have. That is :flagged if we flagged the record,
# or if there is no record, so the caller must not create the content.
# Otherwise it is the record's current status.
class Moderation::Flag
  include Mandate

  initialize_with :content, :author, :cause, record: nil

  def call
    return record.moderation_status.to_sym if record && !record.open_to_flagging?

    flag_record!
    flag_author!
    create_review_item!

    status
  end

  private
  def flag_record!
    return unless flag_record?

    Moderation::FlagContent.(record, cause)
  end

  # If the record was flagged, its review item already shows the text.
  def flag_author!
    return unless purgatory?

    Moderation::FlagUser.(author, cause, text: (content unless flag_record?))
  end

  # A review item about a record shows the record's text. Without a record, the item is about the author.
  def create_review_item!
    return unless review_item?

    Moderation::CreateReviewItem.(record || author, author, cause, text: content)
  end

  # Purgatory already shows all the author's content as pending, so a report doesn't flag the record.
  # If Jev flagged a record, we flag it as well, so the moderator can see which post caused it.
  memoize
  def flag_record?
    return false unless record

    flag_content? || (purgatory? && !cause.report?)
  end

  def review_item?
    review_only? || (flag_content? && record.nil?)
  end

  def status
    return :flagged if record.nil? || flag_record?

    record.moderation_status.to_sym
  end

  def purgatory? = outcome == :purgatory
  def flag_content? = outcome == :flag_content
  def review_only? = outcome == :review_only

  memoize
  def outcome = author.moderation_flag_outcome
end

# This command works out the moderation status a piece of content should have.
# It asks Jev unless the author is trusted, records every call to Jev, and flags the content if Jev flags it.
# Pass a saved record, or the author, the text and what it replies to for content that isn't saved yet,
# such as a mentor's first reply to a mentoring request.
# If it gets a record, it also saves the new status onto the record.
class Moderation::CheckContent
  include Mandate

  initialize_with record: nil, author: nil, content: nil, in_reply_to: nil do
    if record
      @author ||= record.moderation_author
      @content ||= record.moderation_text
    end

    unless author && content && (record || in_reply_to)
      raise ArgumentError,
        "Pass a record, or an author, content and what it replies to"
    end
  end

  def call
    return record.moderation_status.to_sym if record_no_longer_waiting?
    return skip! if author.trusted?

    record_check!
    flag!
    update_record!
    retry_if_unavailable!

    status
  end

  private
  # An author can become trusted while their record waits, such as when a moderator approves them.
  def skip!
    Moderation::UpdateContentStatus.(record, :skipped) if record

    :skipped
  end

  def flag!
    return unless jev_result.flagged?

    flag_result
  end

  # Moderation::Flag flags the record itself, so only a status that isn't flagged is saved here.
  # If Jev didn't answer, the record keeps its status until the later check.
  def update_record!
    return unless record
    return if jev_result.flagged? || jev_result.unavailable?

    Moderation::UpdateContentStatus.(record, status)
  end

  # If Jev is down or busy, the job fails, and Sidekiq retries it with its usual backoff.
  # A first reply checked inline goes through with its provisional status, and the later check takes over.
  def retry_if_unavailable!
    return unless record
    return unless jev_result.unavailable?

    raise Moderation::CheckWithJev::Unavailable
  end

  # If a moderator has decided on the record since it was saved, we leave it alone.
  # If the author is disabled, the record stays unchecked, so it can't become visible if a moderator enables them again.
  def record_no_longer_waiting?
    return false unless record

    !record.awaiting_check? || author.disabled?
  end

  # If Jev flagged the content, Moderation::Flag says which status the content gets.
  # If Jev doesn't answer, the content waits for a later check with its provisional status.
  def status
    return flag_result if jev_result.flagged?
    return :checked if jev_result.passed?

    author.provisional_content_status
  end

  def record_check! = Moderation::RecordCheck.(author, jev_result, record:)

  memoize
  def jev_result
    Moderation::CheckWithJev.(content, type:, thread_title:, replying_to:)
  rescue Moderation::CheckWithJev::Unavailable
    Moderation::Result.unavailable
  end

  memoize
  def flag_result = Moderation::Flag.(content, author, jev_result, record:, context: description)

  # What moderators see the content called, such as "Mentoring post to bob on Ruby: Two Fer".
  # A mentor's first reply has no record to describe it later, so we save the description
  # in English, whichever language its author uses.
  memoize
  def description
    I18n.with_locale(I18n.default_locale) do
      record ? record.moderation_context : in_reply_to.moderation_reply_context
    end
  end

  # A mentor's first reply is checked before it exists, so it replies to the student's request.
  def type = record ? record.moderation_type : :mentoring_first_reply
  def replying_to = record ? record.moderation_replying_to : in_reply_to.moderation_text
  def thread_title = (record || in_reply_to).moderation_thread_title
end

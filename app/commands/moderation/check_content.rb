# This command works out the moderation status a piece of content should have.
# It asks Jev unless the author is trusted, records every call to Jev, and flags the content if Jev flags it.
# Pass a saved record, or the author and the text of content that isn't saved yet.
# If it gets a record, it also saves the new status onto the record.
class Moderation::CheckContent
  include Mandate

  initialize_with record: nil, author: nil, content: nil do
    if record
      @author ||= record.moderation_author
      @content ||= record.moderation_text
    end

    raise ArgumentError, "Pass a record, or an author and content" unless author && content
  end

  def call
    return :skipped if author.trusted?
    return record.moderation_status.to_sym if record_no_longer_waiting?

    record_check!
    flag_if_needed!
    update_record!
    retry_later!

    status
  end

  private
  def record_check!
    Moderation::RecordCheck.(author, jev_result, record:)
  end

  def flag_if_needed!
    return unless jev_result.flagged?

    flag_result
  end

  # Moderation::Flag flags the record itself, so only a result that isn't flagged is saved here.
  # If Jev didn't answer, the record keeps its status until the later check.
  def update_record!
    return unless record
    return if jev_result.flagged? || jev_result.unavailable?

    Moderation::UpdateContentStatus.(record, status, User.system_user)
  end

  def retry_later!
    return unless record
    return unless jev_result.unavailable?

    Moderation::CheckContent.defer(record:, wait: 1.minute)
  end

  # If a moderator has decided on the record since it was saved, we leave it alone.
  # If the author is disabled, the record stays unchecked, so it can't become visible if a moderator enables them again.
  def record_no_longer_waiting?
    return false unless record

    !record.awaiting_check? || author.disabled?
  end

  # If Jev flagged the content, Moderation::Flag says which status the content gets.
  memoize
  def status
    return flag_result if jev_result.flagged?
    return :checked if jev_result.passed?

    unchecked_status
  end

  # If Jev doesn't answer, the content waits for a later check.
  # Until then, an untrusted author's content is hidden and a maturing author's content shows.
  def unchecked_status
    author.untrusted? ? :unchecked_presume_unsafe : :unchecked_presume_safe
  end

  memoize
  def jev_result
    Moderation::CheckWithJev.(content)
  rescue Moderation::CheckWithJev::Unavailable
    Moderation::Result.unavailable
  end

  memoize
  def flag_result = Moderation::Flag.(content, author, jev_result, record:)
end

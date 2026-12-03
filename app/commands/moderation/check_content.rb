# This command decides whether content needs Jev, asks Jev, and returns the status the content should have.
# The content can be a saved record or a string. A mentor's first post is a string,
# because we check it before the discussion exists, so the caller passes its author.
#
# If the content is a record, this command writes the new status onto it.
# If it is a string, the caller creates the record with the returned status.
class Moderation::CheckContent
  include Mandate

  initialize_with :content, author: nil

  def call
    raise ArgumentError, "A string needs an author" if content.is_a?(String) && @author.nil?

    return current_status unless check_needed?

    Moderation::RecordCheck.(author, result, content: (content if record?)) unless result.skipped?
    flag! if result.flagged?
    Moderation::SetContentStatus.(content, status, User.system_user) if record? && !result.flagged?

    status
  end

  memoize
  def status
    case result.status
    when :passed then :checked
    when :skipped then :skipped
    when :flagged then :flagged
    else :unclassified
    end
  end

  private
  # If a moderator is already deciding on the record, or it is no longer waiting for Jev, we leave it alone.
  # If the author is disabled, the record stays unchecked, so it can't become visible if a moderator enables them again.
  def check_needed? = !record? || (content.awaiting_check? && !author.disabled?)

  def current_status = content.moderation_status.to_sym

  def flag!
    Moderation::Flag.(content, author:, source: :jev, reason: result.reason, flagged_question: result.flagged_question)
  end

  # If Jev is down, Sidekiq retries a record later.
  # A string has nothing to retry, so the caller saves it as unclassified and HandleContent checks it later.
  memoize
  def result
    return Moderation::Result.skipped unless author.content_needs_checking?

    Moderation::CheckWithJev.(text)
  rescue Moderation::CheckWithJev::Unavailable
    raise if record?

    Moderation::Result.unavailable
  end

  def text = record? ? content.moderation_text : content

  def record? = !content.is_a?(String)

  memoize
  def author = @author || content.moderation_author
end

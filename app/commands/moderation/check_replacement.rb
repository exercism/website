# Asks Jev about text that replaced some earlier text, such as a forum thread's
# new title. Nothing is hidden and no status changes. If Jev flags the text,
# moderators get a review item that keeps the earlier text, so that rejecting
# it can put the earlier text back. Trusted authors' text isn't checked.
class Moderation::CheckReplacement
  include Mandate

  initialize_with subject: Mandate::NO_DEFAULT, author: Mandate::NO_DEFAULT, text: Mandate::NO_DEFAULT,
    replaced_text: Mandate::NO_DEFAULT, record: nil

  def call
    return if author.trusted?
    return unless still_current?

    record_check!
    retry_if_unavailable!
    create_review_item!
  end

  private
  def create_review_item!
    return unless jev_result.flagged?

    Moderation::CreateReviewItem.(subject, author, jev_result, text:, record:, context:, replaced_text:)
  end

  # If Jev is down or busy, the job fails, and Sidekiq retries it with its usual backoff.
  def retry_if_unavailable!
    return unless jev_result.unavailable?

    raise Moderation::CheckWithJev::Unavailable
  end

  # The text may have changed again by the time the check runs. Then the newer text has its own check.
  def still_current? = subject.moderation_text == text
  def record_check! = Moderation::RecordCheck.(author, jev_result, record:)

  memoize
  def jev_result
    Moderation::CheckWithJev.(text, type: subject.moderation_type)
  rescue Moderation::CheckWithJev::Unavailable
    Moderation::Result.unavailable
  end

  memoize
  def context = I18n.with_locale(I18n.default_locale) { subject.moderation_context }
end

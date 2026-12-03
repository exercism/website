# Runs in a Sidekiq job after content is saved as unchecked_presume_unsafe or unchecked_presume_safe.
# If Jev is unavailable, the job raises and Sidekiq retries it. Nothing sweeps up content
# that is still unchecked after the retries run out.
class Moderation::CheckContent
  include Mandate

  initialize_with :content

  def call
    return unless content.awaiting_check?
    return if author.disabled?

    Moderation::RecordCheck.(content, result) unless result.skipped?
    result.flagged? ? flag! : clear!
  end

  private
  def flag!
    Moderation::FlagContent.(content, source: :jev, reason: result.reason, flagged_question: result.flagged_question)
  end

  def clear! = Moderation::SetContentStatus.(content, :checked, nil)

  memoize
  def author = content.moderation_author

  memoize
  def result
    return Moderation::Result.skipped unless author.content_needs_checking?

    Moderation::CheckWithJev.(content.moderation_text)
  end
end

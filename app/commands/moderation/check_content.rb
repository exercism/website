# Runs in a Sidekiq job after content is saved as checking, or saved as none by a maturing author.
class Moderation::CheckContent
  include Mandate

  initialize_with :content

  def call
    return unless content.awaiting_check?
    return if author.disabled?

    result.flagged? ? flag! : clear!
  end

  private
  def flag!
    Moderation::FlagContent.(content, source: :jev, reason: result.reason, flagged_question: result.flagged_question)
  end

  def clear! = Moderation::SetContentStatus.(content, :none, nil)

  memoize
  def author = content.moderation_author

  memoize
  def result
    return Moderation::Result.not_flagged unless author.content_needs_checking?

    Moderation::CheckWithJev.(content.moderation_text)
  end
end

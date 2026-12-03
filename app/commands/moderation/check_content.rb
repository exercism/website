# Runs in a Sidekiq job after content is saved as checking, or saved as none by a maturing author.
class Moderation::CheckContent
  include Mandate

  initialize_with :content

  def call
    return unless content.moderation_checking? || content.moderation_none?
    return if author.disabled?

    flagged? ? flag! : clear!
  end

  private
  def flagged? = !author.trusted? && verdict.flagged?

  def flag!
    Moderation::FlagContent.(content, source: :jev, reason: verdict.reason, flagged_question: verdict.flagged_question)
  end

  def clear! = Moderation::SetContentStatus.(content, :none, nil)

  memoize
  def author = content.moderation_author

  memoize
  def verdict = Moderation::CheckWithJev.(content.moderation_text)
end

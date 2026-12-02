# Runs in a Sidekiq job after content is saved as checking, or saved as none by a maturing author.
class Moderation::CheckContent
  include Mandate

  initialize_with :content

  def call
    return unless content.moderation_checking? || content.moderation_none?

    author = content.moderation_author
    return if author.disabled?
    return clear! if author.trusted?

    verdict = Moderation::AskJev.(content.moderation_text)
    return clear! unless verdict.flagged?

    Moderation::FlagContent.(content, source: :jev, reason: verdict.reason, flagged_question: verdict.flagged_question)
  end

  private
  def clear!
    content.update!(moderation_status: :none) if content.moderation_checking?
    Moderation::ReleaseNotifications.(content)
  end
end

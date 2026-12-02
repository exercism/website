class Moderation::CheckContent
  include Mandate

  initialize_with :author, :content

  def call
    return if author.trusted? || author.moderation_approved? || author.disabled?

    verdict = Moderation::AskJev.(content)
    return unless verdict.flagged?

    Moderation::ApplyFlag.(author, content, verdict.reason)
  end
end

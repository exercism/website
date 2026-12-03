# Flags a piece of content and records why, so a moderator can decide.
class Moderation::FlagContent
  include Mandate

  initialize_with :content, source: :system, reason: nil, reporter: nil, flagged_question: nil

  def call
    return if content.moderation_approved? || content.moderation_rejected?
    return if author.disabled? || author.moderation_exempt?

    ActiveRecord::Base.transaction do
      Moderation::SetContentStatus.(content, :flagged, reporter || User.system_user, reason:)
      Moderation::CreateItem.(content, author, source, reason:, reporter:, flagged_question:)
    end

    Moderation::FlagUser.(author, source:, reason:, reporter:, flagged_question:) if author.untrusted?
  end

  private
  memoize
  def author = content.moderation_author
end

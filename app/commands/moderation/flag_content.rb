# Flags a piece of content and records why, so a moderator can decide.
# Each content type has a thin subclass, such as Moderation::FlagDiscussionPost.
class Moderation::FlagContent
  include Mandate

  initialize_with :content, source: :system, reason: nil, reporter: nil, flagged_question: nil

  def call
    return if content.moderation_approved? || content.moderation_rejected?

    author = content.moderation_author
    return if author.disabled? || [User::IHID_USER_ID, User::SYSTEM_USER_ID].include?(author.id)

    ActiveRecord::Base.transaction do
      content.update!(moderation_status: :flagged)
      Moderation::CreateItem.(content, author, source, reason:, reporter:, flagged_question:)
      ModerationAction.create!(actor: reporter || User.system_user, user: author, subject: content, action: "content_flagged", reason:)
    end

    Moderation::FlagUser.(author, source:, reason:, reporter:, flagged_question:) if author.untrusted?
  end
end

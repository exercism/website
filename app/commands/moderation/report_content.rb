# A maturing or trusted user reports a piece of content.
# Each content type has a thin subclass, such as Moderation::ReportDiscussionPost.
class Moderation::ReportContent
  include Mandate

  DAILY_LIMIT = 10

  class NotAllowed < RuntimeError; end
  class DailyLimitReached < RuntimeError; end

  initialize_with :content, :reporter, :reason

  def call
    raise NotAllowed, "You cannot report your own post." if author.id == reporter.id
    raise NotAllowed, "You cannot report posts yet." if reporter.untrusted? || reporter.disabled?
    raise DailyLimitReached, "You have reached today's limit of #{DAILY_LIMIT} reports." if reports_today >= DAILY_LIMIT
    return if content.moderation_approved? || content.moderation_rejected?

    case author.trust_level
    when :trusted
      Moderation::CreateItem.(content, author, :report, reason:, reporter:)
    when :maturing
      Moderation::FlagContent.(content, source: :report, reason:, reporter:)
    else
      Moderation::FlagUser.(author, source: :report, reason:, reporter:, text: content.moderation_text)
    end
  end

  private
  def author = content.moderation_author

  def reports_today
    ModerationItem.where(reporter:, source: :report).where(created_at: 24.hours.ago..).count
  end
end

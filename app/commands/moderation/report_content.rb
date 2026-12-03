# A maturing or trusted user reports a piece of content.
class Moderation::ReportContent
  include Mandate

  DAILY_LIMIT = 10

  class NotAllowed < RuntimeError; end
  class DailyLimitReached < RuntimeError; end

  initialize_with :content, :reporter, :reason

  def call
    raise NotAllowed, "You cannot report your own post." if author.id == reporter.id
    raise NotAllowed, "You cannot report posts yet." unless reporter.can_report?
    raise DailyLimitReached, "You have reached today's limit of #{DAILY_LIMIT} reports." if reports_today >= DAILY_LIMIT

    Moderation::FlagContent.(content, source: :report, reason:, reporter:)
  end

  private
  def author = content.moderation_author

  def reports_today
    ModerationItem.where(reporter:, source: :report).where(created_at: 24.hours.ago..).count
  end
end

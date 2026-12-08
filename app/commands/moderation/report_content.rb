# A maturing or trusted user reports a record written by someone else.
class Moderation::ReportContent
  include Mandate

  DAILY_LIMIT = 10
  I18N_SCOPE = "commands.moderation_report_content.errors".freeze

  class NotAllowed < RuntimeError; end
  class DailyLimitReached < RuntimeError; end

  initialize_with :record, :reporter, :reason

  def call
    raise NotAllowed, error_message(:own_post) if author.id == reporter.id
    raise NotAllowed, error_message(:not_allowed_yet) unless reporter.can_report?
    return record.moderation_status.to_sym if already_reported?
    raise DailyLimitReached, error_message(:daily_limit_reached, limit: DAILY_LIMIT) if reports_today >= DAILY_LIMIT

    Moderation::Flag.(record.moderation_text, author, Moderation::Report.new(reporter:, reason:), record:)
  end

  private
  # A second report from the same person adds nothing for the moderator, so it changes nothing.
  def already_reported? = Moderation::RetrieveReportedIds.([record], reporter).any?

  def reports_today
    ModerationItem.where(reporter:, source: :report).where(created_at: 24.hours.ago..).count
  end

  def error_message(key, **) = I18n.t("#{I18N_SCOPE}.#{key}", **)

  memoize
  def author = record.moderation_author
end

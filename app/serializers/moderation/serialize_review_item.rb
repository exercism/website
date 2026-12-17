# One reason a moderator needs to look at a user or a post.
# The reporter's history is { made:, dismissed: }, from Moderation::CountReportsByReporter.
class Moderation::SerializeReviewItem
  include Mandate

  initialize_with :item, reporter_history: nil

  def call
    {
      id: item.id,
      source: item.source,
      reason: item.reason,
      flagged_question: item.flagged_question,
      score: item.score&.to_f,
      content: item.content_snapshot.presence || record&.moderation_text,
      context: record&.moderation_context || item.context.presence,
      record: serialized_record,
      reporter: serialized_reporter,
      created_at: item.created_at.iso8601
    }
  end

  private
  def serialized_record
    return unless record

    { label: record.moderation_label, url: record.moderation_url, posted_at: record.created_at.iso8601 }
  end

  def serialized_reporter
    return unless reporter

    {
      handle: reporter.handle,
      num_reports: reporter_history&.fetch(:made),
      num_dismissed_reports: reporter_history&.fetch(:dismissed),
      links: { profile: reporter.profile? ? Exercism::Routes.profile_path(reporter.handle) : nil }
    }
  end

  def record = item.record
  def reporter = item.reporter
end

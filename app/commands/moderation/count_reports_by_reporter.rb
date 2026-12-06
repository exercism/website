# Counts the reports each of these users has made, and how many of them a moderator dismissed.
# Moderators use this to spot people whose reports keep being dismissed.
# Returns a hash of reporter id to { made:, dismissed: }.
class Moderation::CountReportsByReporter
  include Mandate

  initialize_with :reporter_ids

  def call
    reporter_ids.uniq.index_with do |id|
      { made: num_made.fetch(id, 0), dismissed: num_dismissed.fetch(id, 0) }
    end
  end

  private
  memoize
  def num_made = reports.group(:reporter_id).count

  memoize
  def num_dismissed = reports.where(state: :dismissed).group(:reporter_id).count

  def reports = ModerationItem.where(reporter_id: reporter_ids, source: :report)
end

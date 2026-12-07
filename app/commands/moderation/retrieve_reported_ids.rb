# The ids of the records that this user has reported, out of the ones given.
# The records must all be of one class. Pages use this to show the user which posts they have reported.
class Moderation::RetrieveReportedIds
  include Mandate

  initialize_with :records, :reporter

  def call
    return [] if reporter.nil? || records.empty?

    ModerationItem.from_report.where(reporter:, record: records).distinct.pluck(:record_id)
  end
end

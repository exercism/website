require "test_helper"

class Moderation::ReportTest < ActiveSupport::TestCase
  test "has the reporter and reason, and reports itself as a report" do
    reporter = create :user
    report = Moderation::Report.new(reporter:, reason: "Rude")

    assert_equal [reporter, "Rude", :report, true, nil],
      [report.reporter, report.reason, report.source, report.report?, report.flagged_question]
  end
end

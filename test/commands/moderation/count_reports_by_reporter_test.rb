require "test_helper"

class Moderation::CountReportsByReporterTest < ActiveSupport::TestCase
  test "counts the reports each reporter made and how many were dismissed" do
    author = create :user, roles: []
    reporter = create :user
    quiet = create :user
    2.times { Moderation::CreateReviewItem.(create(:solution_comment, author:), author, report_cause(reporter:)) }
    Moderation::CreateReviewItem.(create(:solution_comment, author:), author, report_cause(reporter:)).
      close!(state: :dismissed, actor: create(:user))
    Moderation::CreateReviewItem.(author, author, jev_flagged)

    expected = { reporter.id => { made: 3, dismissed: 1 }, quiet.id => { made: 0, dismissed: 0 } }
    assert_equal expected, Moderation::CountReportsByReporter.([reporter.id, quiet.id, reporter.id])
  end
end

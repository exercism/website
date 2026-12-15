require "test_helper"

class Github::RepairMissedActivityTest < ActiveSupport::TestCase
  test "starts tracking an item from before activity was tracked without marking it" do
    issue = create :github_issue
    updated_at = Time.utc(2026, 12, 1, 10)

    Github::RepairMissedActivity.(issue, updated_at)

    assert_equal updated_at, issue.reload.last_activity_at
    refute issue.agent_pending?
  end

  test "marks an item that GitHub updated after the last activity received" do
    pull_request = create :github_pull_request, last_activity_at: Time.utc(2026, 12, 1, 10)
    updated_at = Time.utc(2026, 12, 2, 10)

    Github::RepairMissedActivity.(pull_request, updated_at)

    assert_equal updated_at, pull_request.reload.agent_pending_since
  end

  test "leaves an item with no activity since the last received" do
    last_activity_at = Time.utc(2026, 12, 2, 10)
    issue = create :github_issue, last_activity_at: last_activity_at

    Github::RepairMissedActivity.(issue, last_activity_at - 1.hour)

    assert_equal last_activity_at, issue.reload.last_activity_at
    refute issue.agent_pending?
  end

  test "marks an item whose opening was missed" do
    issue = create :github_issue
    updated_at = Time.utc(2026, 12, 1, 10)

    Github::RepairMissedActivity.(issue, updated_at, missed_opening: true)

    assert_equal updated_at, issue.reload.agent_pending_since
  end

  test "does nothing without GitHub's time" do
    issue = create :github_issue

    Github::RepairMissedActivity.(issue, nil, missed_opening: true)

    assert_nil issue.reload.last_activity_at
    refute issue.agent_pending?
  end
end

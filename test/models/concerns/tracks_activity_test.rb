require "test_helper"

class TracksActivityTest < ActiveSupport::TestCase
  test "records the time received and the activity's own time" do
    issue = create :github_issue
    commented_at = Time.utc(2026, 12, 1, 10)

    freeze_time do
      issue.record_activity!(commented_at)

      assert_equal Time.current, issue.last_activity_at
      assert_equal commented_at, issue.agent_pending_since
    end
  end

  test "uses the time received for activity with no time of its own" do
    pull_request = create :github_pull_request

    freeze_time do
      pull_request.record_activity!

      assert_equal Time.current, pull_request.last_activity_at
      assert_equal Time.current, pull_request.agent_pending_since
    end
  end

  test "keeps the earliest unhandled activity" do
    thread = create :forum_thread
    first = Time.utc(2026, 12, 1, 10)

    thread.record_activity!(first)
    thread.record_activity!(first + 1.hour)

    assert_equal first, thread.agent_pending_since
  end

  test "moves back to an older activity that arrives late" do
    issue = create :github_issue
    later = Time.utc(2026, 12, 1, 10)

    issue.record_activity!(later)
    issue.record_activity!(later - 1.hour)

    assert_equal later - 1.hour, issue.agent_pending_since
  end

  test "agent_pending lists the items with unhandled activity" do
    pending = create :github_issue, :random
    create :github_issue, :random
    pending.record_activity!

    assert_equal [pending], Github::Issue.agent_pending.to_a
    assert pending.agent_pending?
  end
end

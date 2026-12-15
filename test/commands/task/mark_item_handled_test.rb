require "test_helper"

class Task::MarkItemHandledTest < ActiveSupport::TestCase
  test "clears the item when nothing newer has arrived" do
    issue = create :github_issue
    issue.record_activity!

    assert Task::MarkItemHandled.(issue, issue.last_activity_at)

    refute issue.reload.agent_pending?
  end

  test "keeps the item pending from where it was when something newer has arrived" do
    issue = create :github_issue
    first = Time.utc(2026, 12, 1, 10)
    issue.record_activity!(first)
    read_at = issue.last_activity_at
    travel 1.second
    issue.record_activity!(first + 1.hour)

    refute Task::MarkItemHandled.(issue, read_at)

    assert_equal first, issue.reload.agent_pending_since
  end

  test "compares to the microsecond" do
    thread = create :forum_thread
    thread.record_activity!
    sent_back = Time.iso8601(thread.last_activity_at.iso8601(6))

    assert Task::MarkItemHandled.(thread, sent_back)
  end
end

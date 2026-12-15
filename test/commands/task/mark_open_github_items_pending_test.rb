require "test_helper"

class Task::MarkOpenGithubItemsPendingTest < ActiveSupport::TestCase
  test "marks the open issues and pull requests in public repos" do
    open_issue = create :github_issue, :random
    closed_issue = create :github_issue, :random, status: :closed
    private_issue = create :github_issue, :random, private_repo: true
    open_pull_request = create :github_pull_request, :random, state: :open
    merged_pull_request = create :github_pull_request, :random, state: :merged
    thread = create :forum_thread

    freeze_time do
      assert_equal({ issues: 1, pull_requests: 1 }, Task::MarkOpenGithubItemsPending.())

      assert_equal Time.current, open_issue.reload.agent_pending_since
      assert_equal Time.current, open_pull_request.reload.agent_pending_since
    end
    [closed_issue, private_issue, merged_pull_request, thread].each { |item| refute item.reload.agent_pending? }
  end

  test "keeps an earlier unhandled activity" do
    issue = create :github_issue, :random
    issue.record_activity!(Time.utc(2026, 12, 1, 10))

    Task::MarkOpenGithubItemsPending.()

    assert_equal Time.utc(2026, 12, 1, 10), issue.reload.agent_pending_since
  end
end

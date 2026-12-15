require "test_helper"

class RecordGithubActivityJobTest < ActiveJob::TestCase
  test "records a comment on an issue" do
    issue = create :github_issue, repo: "exercism/ruby", number: 5
    commented_at = Time.utc(2026, 12, 1, 10)

    RecordGithubActivityJob.perform_now(
      repo: "exercism/ruby", number: 5, pull_request: false, occurred_at: commented_at, received_at: Time.current
    )

    assert_equal commented_at, issue.reload.agent_pending_since
  end

  test "records a review on a pull request" do
    pull_request = create :github_pull_request, repo: "exercism/ruby", number: 5
    create :github_issue, repo: "exercism/ruby", number: 5
    received_at = Time.utc(2026, 12, 1, 10)

    RecordGithubActivityJob.perform_now(
      repo: "exercism/ruby", number: 5, pull_request: true, occurred_at: nil, received_at:
    )

    assert_equal received_at, pull_request.reload.agent_pending_since
    refute Github::Issue.agent_pending.exists?
  end

  test "ignores an item the website doesn't know" do
    RecordGithubActivityJob.perform_now(
      repo: "exercism/ruby", number: 5, pull_request: true, occurred_at: nil, received_at: Time.current
    )

    refute Github::PullRequest.exists?
  end
end

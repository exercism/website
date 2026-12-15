require "test_helper"

class ProcessIssueUpdateJobTest < ActiveJob::TestCase
  non_deleted_actions = %w[opened edited closed reopened labeled unlabeled transferred]
  non_deleted_actions.each do |action|
    test "creates issue record when action is #{action}" do
      ProcessIssueUpdateJob.perform_now(
        action:,
        node_id: "MDU6SXNzdWU3MjM2MjUwMTI=",
        html_url: 'https://github.com/exercism/ruby/issues/999',
        number: 999,
        title: "grep is failing on Windows",
        state: "OPEN",
        repo: "exercism/ruby",
        labels: %w[bug good-first-issue],
        opened_at: Time.parse("2020-10-17T02:39:37Z").utc,
        opened_by_username: "SleeplessByte"
      )

      issue = Github::Issue.find_by(node_id: "MDU6SXNzdWU3MjM2MjUwMTI=")
      assert_equal "MDU6SXNzdWU3MjM2MjUwMTI=", issue.node_id
      assert_equal 999, issue.number
      assert_equal "grep is failing on Windows", issue.title
      assert_equal "exercism/ruby", issue.repo
      assert_equal :open, issue.status
      assert_equal %w[bug good-first-issue], issue.labels.pluck(:name)
      assert_equal Time.parse("2020-10-17T02:39:37Z").utc, issue.opened_at
      assert_equal "SleeplessByte", issue.opened_by_username
    end
  end

  test "deletes issue record and labels when action is deleted" do
    issue = create :github_issue, node_id: "MDU6SXNzdWU3MjM2MjUwMTI="
    create(:github_issue_label, issue:)

    ProcessIssueUpdateJob.perform_now(
      action: "deleted",
      node_id: issue.node_id,
      html_url: issue.github_url,
      number: issue.number,
      title: issue.title,
      state: "OPEN",
      repo: issue.repo,
      labels: issue.labels.pluck(:name),
      opened_at: issue.opened_at,
      opened_by_username: issue.opened_by_username
    )

    refute Github::Issue.where(node_id: "MDU6SXNzdWU3MjM2MjUwMTI=").any?
  end

  test "records the opening at the issue's own time" do
    ProcessIssueUpdateJob.perform_now(
      action: "opened", node_id: "I_1", html_url: 'https://github.com/exercism/ruby/issues/999', number: 999,
      title: "grep is failing", state: "OPEN", repo: "exercism/ruby", labels: [],
      opened_at: Time.utc(2026, 12, 1, 10), opened_by_username: "SleeplessByte",
      private_repo: true, received_at: Time.utc(2026, 12, 1, 11)
    )

    issue = Github::Issue.find_by(node_id: "I_1")
    assert_equal Time.utc(2026, 12, 1, 10), issue.agent_pending_since
    assert issue.private_repo?
  end

  %w[closed reopened labeled unlabeled assigned unassigned].each do |action|
    test "records #{action} at the time it arrived" do
      ProcessIssueUpdateJob.perform_now(
        action:, node_id: "I_1", html_url: 'https://github.com/exercism/ruby/issues/999', number: 999,
        title: "grep is failing", state: "OPEN", repo: "exercism/ruby", labels: [],
        opened_at: Time.utc(2026, 12, 1, 10), opened_by_username: "SleeplessByte", received_at: Time.utc(2026, 12, 1, 11)
      )

      assert_equal Time.utc(2026, 12, 1, 11), Github::Issue.find_by(node_id: "I_1").agent_pending_since
    end
  end

  %w[edited transferred].each do |action|
    test "doesn't record #{action} as activity" do
      ProcessIssueUpdateJob.perform_now(
        action:, node_id: "I_1", html_url: 'https://github.com/exercism/ruby/issues/999', number: 999,
        title: "grep is failing", state: "OPEN", repo: "exercism/ruby", labels: [],
        opened_at: Time.utc(2026, 12, 1, 10), opened_by_username: "SleeplessByte", received_at: Time.utc(2026, 12, 1, 11)
      )

      refute Github::Issue.find_by(node_id: "I_1").agent_pending?
    end
  end

  test "keeps the private flag when the update doesn't say" do
    issue = create :github_issue, node_id: "I_1", private_repo: true

    ProcessIssueUpdateJob.perform_now(
      action: "edited", node_id: "I_1", html_url: issue.github_url, number: issue.number,
      title: "grep is failing", state: "OPEN", repo: issue.repo, labels: [],
      opened_at: issue.opened_at, opened_by_username: "SleeplessByte"
    )

    assert issue.reload.private_repo?
  end
end

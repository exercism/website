class ProcessIssueUpdateJob < ApplicationJob
  queue_as :default

  ACTIVITY_ACTIONS = %w[opened closed reopened labeled unlabeled assigned unassigned].freeze

  def perform(issue_data)
    if issue_data[:action] == 'deleted'
      Github::Issue::Destroy.(issue_data[:node_id])
      return
    end

    issue = Github::Issue::CreateOrUpdate.(
      issue_data[:node_id],
      number: issue_data[:number],
      title: issue_data[:title],
      state: issue_data[:state],
      repo: issue_data[:repo],
      labels: issue_data[:labels],
      opened_at: issue_data[:opened_at],
      opened_by_username: issue_data[:opened_by_username],
      **issue_data.slice(:private_repo)
    )
    record_activity!(issue, issue_data)
    User::ReputationToken::AwardForIssue.(**issue_data)
  end

  private
  def record_activity!(issue, issue_data)
    return unless ACTIVITY_ACTIONS.include?(issue_data[:action])

    issue.record_activity!(issue_data[:action] == "opened" ? issue_data[:opened_at] : issue_data[:received_at])
  end
end

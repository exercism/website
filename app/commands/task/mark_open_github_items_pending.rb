# Marks every open issue and pull request in the org's public repos as having
# activity that exercism-agent hasn't handled, so the agent sorts them into
# tasks. It is run once, when tasks start (bin/rails tasks:backfill). Returns
# how many issues and pull requests it marked.
class Task::MarkOpenGithubItemsPending
  include Mandate

  def call
    {
      issues: Github::Issue.status_open.where(private_repo: false).record_activity!,
      pull_requests: Github::PullRequest.open.where(private_repo: false).record_activity!
    }
  end
end

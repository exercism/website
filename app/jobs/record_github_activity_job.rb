class RecordGithubActivityJob < ApplicationJob
  queue_as :default

  def perform(repo:, number:, pull_request:, occurred_at:, received_at:)
    model = pull_request ? Github::PullRequest : Github::Issue
    item = model.find_by(repo:, number:)
    return unless item

    item.record_activity!(occurred_at || received_at)
  end
end

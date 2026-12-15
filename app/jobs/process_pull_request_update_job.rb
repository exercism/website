class ProcessPullRequestUpdateJob < ApplicationJob
  queue_as :default

  REVIEW_ACTIONS = %w[closed edited opened reopened labeled unlabeled].freeze
  ACTIVITY_ACTIONS = %w[
    synchronize ready_for_review review_requested assigned unassigned labeled unlabeled opened closed reopened
  ].freeze

  def self.perform_later(pull_request_update)
    return unless self.worth_queuing?(pull_request_update)

    super(pull_request_update)
  end

  def self.worth_queuing?(pull_request_update)
    (REVIEW_ACTIONS + ACTIVITY_ACTIONS).include?(pull_request_update[:action])
  end

  def perform(pull_request_update)
    add_reviews!(pull_request_update)

    pull_request = Github::PullRequest::CreateOrUpdate.(
      pull_request_update[:node_id],
      number: pull_request_update[:number],
      title: pull_request_update[:title],
      author_username: pull_request_update[:author_username],
      merged_by_username: pull_request_update[:merged_by_username],
      repo: pull_request_update[:repo],
      state: state(pull_request_update),
      data: pull_request_update.except(:received_at, :private_repo),
      **pull_request_update.slice(:reviews, :private_repo)
    )

    record_activity!(pull_request, pull_request_update)
    User::ReputationToken::AwardForPullRequest.(**pull_request_update) if award_reputation_tokens?(pull_request_update)
  end

  private
  # The update doesn't include the reviews, so they are fetched for the
  # actions that reputation tokens look at.
  def add_reviews!(pull_request_update)
    return unless REVIEW_ACTIONS.include?(pull_request_update[:action])

    pull_request_update[:reviews] = reviews(pull_request_update[:repo], pull_request_update[:number])
  end

  def record_activity!(pull_request, pull_request_update)
    return unless ACTIVITY_ACTIONS.include?(pull_request_update[:action])

    occurred_at = pull_request_update[:action] == "opened" ? pull_request_update[:created_at] : pull_request_update[:received_at]
    pull_request.record_activity!(occurred_at)
  end

  def award_reputation_tokens?(pull_request_update)
    %w[closed labeled unlabeled].include?(pull_request_update[:action])
  end

  def state(pull_request_update)
    return :merged if !!pull_request_update[:merged]

    pull_request_update[:state].downcase.to_sym
  end

  def reviews(repo, number)
    Exercism.octokit_client.pull_request_reviews(repo, number).map do |review|
      {
        node_id: review[:node_id],
        reviewer_username: review[:user][:login],
        submitted_at: review[:submitted_at]
      }
    end
  end
end

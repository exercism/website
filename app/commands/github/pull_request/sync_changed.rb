class Github::PullRequest::SyncChanged
  include Mandate

  LAST_SYNCED_AT_KEY = "github_pull_requests_last_synced_at".freeze

  # When the last sync of every pull request started. We go back to
  # here if Redis has lost the time of the last successful sync.
  LAST_FULL_SYNC_AT = Time.utc(2026, 12, 21, 1)

  # During an outage, GitHub's search can keep working while missing recent updates
  OVERLAP = 7.days

  initialize_with :started_at

  def call
    sync_pull_requests!
    record_success!
  end

  private
  def sync_pull_requests!
    Github::PullRequest::RetrieveChanged.(last_synced_at - OVERLAP).each do |data|
      sync_pull_request!(data)
    rescue StandardError => e
      @failed = true
      Sentry.capture_exception(e)
    end
  end

  def sync_pull_request!(data)
    pull_request = Github::PullRequest::CreateOrUpdate.(
      data[:node_id],
      number: data[:number],
      title: data[:title],
      author_username: data[:author_username],
      merged_by_username: data[:merged_by_username],
      repo: data[:repo],
      reviews: data[:reviews],
      state: data[:state].to_sym,
      data:
    )
    return if pull_request.open?

    User::ReputationToken::AwardForPullRequest.defer(**data)
  end

  def record_success!
    return if @failed

    redis.set(LAST_SYNCED_AT_KEY, started_at.utc.iso8601)
  end

  def last_synced_at
    value = redis.get(LAST_SYNCED_AT_KEY)
    value ? Time.iso8601(value) : LAST_FULL_SYNC_AT
  end

  def redis = Exercism.redis_cache_client
end

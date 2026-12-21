class Github::PullRequest::RetrieveChanged
  include Mandate

  # GitHub never returns more results than this for one search
  MAX_SEARCH_RESULTS = 1000

  initialize_with :since

  def call
    updated_since = since.utc
    cursor = nil
    results = {}

    loop do
      page_data = fetch_page(updated_since, cursor)
      search = page_data[:data][:search]
      search[:nodes].each { |pr| results[pr[:id]] = pr }

      unless search[:pageInfo][:hasNextPage]
        raise "Too many pull requests updated at #{updated_since.iso8601}" if search[:issueCount] > MAX_SEARCH_RESULTS

        break
      end

      # Search's cursors are offsets, so if a pull request is updated while we're paging,
      # the next page would skip one. Starting a new search from the last time we've
      # seen avoids that, and keeps each search under GitHub's limit.
      last_updated_at = Time.parse(search[:nodes].last[:updatedAt]).utc
      if last_updated_at > updated_since
        updated_since = last_updated_at
        cursor = nil
      else
        cursor = search[:pageInfo][:endCursor]
      end

      handle_rate_limit(page_data[:data][:rateLimit])
    end

    results.values.map { |node| transform(node) }
  end

  private
  def fetch_page(updated_since, cursor)
    search_query = "org:exercism is:pr is:public updated:>=#{updated_since.iso8601} sort:updated-asc"
    query = <<~QUERY.strip
      query {
        search(query: "#{search_query}", type: ISSUE, first: 100#{%(, after: "#{cursor}") if cursor}) {
          issueCount
          nodes {
            ... on PullRequest {
              id
              url
              title
              number
              createdAt
              updatedAt
              closedAt
              state
              merged
              mergedAt
              mergedBy {
                login
              }
              repository {
                nameWithOwner
              }
              labels(first: 100) {
                nodes {
                  name
                }
              }
              author {
                login
              }
              reviews(first: 100) {
                nodes {
                  id
                  submittedAt
                  author {
                    login
                  }
                }
              }
            }
          }
          pageInfo {
            hasNextPage
            endCursor
          }
        }
        rateLimit {
          remaining
          resetAt
        }
      }
    QUERY

    response = Exercism.octokit_graphql_client.post("https://api.github.com/graphql", { query: }.to_json).to_h
    raise "Error searching for pull requests: #{response[:errors]}" if response[:errors].present?

    response
  end

  def transform(node)
    # We're transforming the GraphQL response to the format used to call
    # User::ReputationToken::AwardForPullRequest that is called when the
    # pull request update webhook fires.
    # This allows us to work with pull requests using a single code path.
    {
      action: node[:state].casecmp?('open') ? 'opened' : 'closed',
      author_username: node[:author].present? ? node[:author][:login] : nil,
      url: "https://api.github.com/repos/#{node[:repository][:nameWithOwner]}/pulls/#{node[:number]}",
      html_url: node[:url],
      labels: node[:labels][:nodes].map { |label| label[:name] },
      state: node[:state].downcase,
      node_id: node[:id],
      number: node[:number],
      title: node[:title],
      repo: node[:repository][:nameWithOwner],
      created_at: node[:createdAt].present? ? Time.parse(node[:createdAt]).utc : nil,
      closed_at: node[:closedAt].present? ? Time.parse(node[:closedAt]).utc : nil,
      merged: node[:merged],
      merged_at: node[:mergedAt].present? ? Time.parse(node[:mergedAt]).utc : nil,
      merged_by_username: node[:mergedBy].present? ? node[:mergedBy][:login] : nil,
      reviews: node[:reviews][:nodes].map do |review|
        {
          node_id: review[:id],
          submitted_at: review[:submittedAt].present? ? Time.parse(review[:submittedAt]).utc : nil,
          reviewer_username: review[:author].present? ? review[:author][:login] : nil
        }
      end
    }
  end

  def handle_rate_limit(rate_limit_data)
    # If the rate limit was exceeded, sleep until it resets
    return if rate_limit_data[:remaining].positive?

    reset_at = Time.parse(rate_limit_data[:resetAt]).utc
    seconds_until_reset = reset_at - Time.now.utc
    sleep(seconds_until_reset.ceil)
  end
end

require "test_helper"

class Github::PullRequest::RetrieveChangedTest < ActiveSupport::TestCase
  test "returns pull requests in the format used by the webhooks" do
    stub_search(
      "2026-12-21T01:00:00Z",
      node(
        19,
        state: 'MERGED',
        closedAt: '2021-02-07T18:24:47Z',
        merged: true,
        mergedAt: '2021-02-07T18:24:47Z',
        mergedBy: { login: 'iHiD' },
        labels: { nodes: [{ name: 'x:size/large' }] },
        reviews: { nodes: [{ id: 'review_1', submittedAt: '2021-02-06T22:44:33Z', author: { login: 'DJ' } }] }
      )
    )

    expected = [{
      action: "closed",
      author_username: "ErikSchierboom",
      url: "https://api.github.com/repos/exercism/ruby/pulls/19",
      html_url: "https://github.com/exercism/ruby/pull/19",
      labels: ['x:size/large'],
      state: "merged",
      node_id: 'pr_19',
      number: 19,
      title: "The cat sat on the mat",
      repo: 'exercism/ruby',
      created_at: Time.utc(2021, 2, 5, 15, 29, 25),
      closed_at: Time.utc(2021, 2, 7, 18, 24, 47),
      merged: true,
      merged_at: Time.utc(2021, 2, 7, 18, 24, 47),
      merged_by_username: "iHiD",
      reviews: [{ node_id: "review_1", submitted_at: Time.utc(2021, 2, 6, 22, 44, 33), reviewer_username: "DJ" }]
    }]
    assert_equal expected, retrieve
  end

  test "handles open pull requests with missing users" do
    stub_search(
      "2026-12-21T01:00:00Z",
      node(19, author: nil, reviews: { nodes: [{ id: 'review_1', submittedAt: nil, author: nil }] })
    )

    pr = retrieve.first

    assert_equal 'opened', pr[:action]
    assert_equal 'open', pr[:state]
    assert_nil pr[:author_username]
    assert_nil pr[:merged_by_username]
    assert_equal [{ node_id: 'review_1', submitted_at: nil, reviewer_username: nil }], pr[:reviews]
  end

  test "starts a new search from the last pull request on each page" do
    stub_search(
      "2026-12-21T01:00:00Z",
      node(1, updatedAt: '2026-12-21T02:00:00Z'),
      node(2, updatedAt: '2026-12-21T03:00:00Z'),
      count: 1500, next_page: true
    )
    stub_search(
      "2026-12-21T03:00:00Z",
      node(2, updatedAt: '2026-12-21T03:00:00Z'),
      node(3, updatedAt: '2026-12-21T04:00:00Z')
    )

    assert_equal([1, 2, 3], retrieve.map { |pr| pr[:number] })
  end

  test "uses the latest version of a pull request that is updated while fetching" do
    stub_search(
      "2026-12-21T01:00:00Z",
      node(1, updatedAt: '2026-12-21T02:00:00Z'),
      node(2, updatedAt: '2026-12-21T03:00:00Z'),
      next_page: true
    )
    stub_search(
      "2026-12-21T03:00:00Z",
      node(2, updatedAt: '2026-12-21T03:00:00Z'),
      node(1, updatedAt: '2026-12-21T04:00:00Z', title: 'New title')
    )

    prs = retrieve

    assert_equal 2, prs.size
    assert_equal('New title', prs.find { |pr| pr[:number] == 1 }[:title])
  end

  test "uses the cursor if a whole page was updated at the same time" do
    stub_search("2026-12-21T01:00:00Z", node(1, updatedAt: '2026-12-21T01:00:00Z'), next_page: true)
    stub_search("2026-12-21T01:00:00Z", node(2, updatedAt: '2026-12-21T01:00:00Z'), after: 'next-cursor')

    assert_equal([1, 2], retrieve.map { |pr| pr[:number] })
  end

  test "raises if there are more pull requests than GitHub returns" do
    stub_search("2026-12-21T01:00:00Z", node(1, updatedAt: '2026-12-21T01:00:00Z'), count: 1001)

    assert_raises(RuntimeError) { retrieve }
  end

  test "raises if GitHub returns errors" do
    stub_request(:post, "https://api.github.com/graphql").
      to_return(status: 200, body: { data: { search: nil }, errors: [{ message: 'Timeout' }] }.to_json,
        headers: { 'Content-Type': 'application/json' })

    error = assert_raises(RuntimeError) { retrieve }
    assert_includes error.message, 'Timeout'
  end

  test "waits for rate limit to reset if rate limit was reached while fetching" do
    started_at = Time.now.utc
    rate_limit = { remaining: 0, resetAt: (started_at + 2.seconds).iso8601(3) }
    stub_search("2026-12-21T01:00:00Z", node(1, updatedAt: '2026-12-21T02:00:00Z'), next_page: true, rate_limit:)
    stub_search("2026-12-21T02:00:00Z", node(2, updatedAt: '2026-12-21T03:00:00Z'))

    assert_equal 2, retrieve.size
    assert Time.now.utc - started_at >= 2.seconds
  end

  private
  def retrieve = Github::PullRequest::RetrieveChanged.(Time.utc(2026, 12, 21, 1))

  def stub_search(updated_since, *nodes, after: nil, **response)
    stub_request(:post, "https://api.github.com/graphql").
      with do |request|
        query = JSON.parse(request.body)["query"]
        query.include?("org:exercism is:pr is:public updated:>=#{updated_since} sort:updated-asc") &&
          (after ? query.include?(%(after: "#{after}")) : query.exclude?("after:"))
      end.
      to_return(status: 200, body: {
        data: {
          search: {
            issueCount: response.fetch(:count, nodes.size),
            nodes:,
            pageInfo: { hasNextPage: response.fetch(:next_page, false), endCursor: 'next-cursor' }
          },
          rateLimit: response.fetch(:rate_limit, { remaining: 4991, resetAt: '2026-12-21T15:32:50Z' })
        }
      }.to_json, headers: { 'Content-Type': 'application/json' })
  end

  def node(number, **attributes)
    {
      id: "pr_#{number}",
      url: "https://github.com/exercism/ruby/pull/#{number}",
      title: "The cat sat on the mat",
      number:,
      createdAt: '2021-02-05T15:29:25Z',
      updatedAt: '2026-12-21T02:00:00Z',
      closedAt: nil,
      state: 'OPEN',
      merged: false,
      mergedAt: nil,
      mergedBy: nil,
      repository: { nameWithOwner: 'exercism/ruby' },
      labels: { nodes: [] },
      author: { login: 'ErikSchierboom' },
      reviews: { nodes: [] }
    }.merge(attributes)
  end
end

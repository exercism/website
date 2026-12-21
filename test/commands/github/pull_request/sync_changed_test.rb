require "test_helper"

class Github::PullRequest::SyncChangedTest < ActiveSupport::TestCase
  test "syncs changed pull requests" do
    pr = create :github_pull_request, node_id: 'pr_1', state: :open, title: 'Old title'
    data = pull_request_data(1, title: 'New title')
    Github::PullRequest::RetrieveChanged.stubs(:call).returns([data, pull_request_data(2)])

    Github::PullRequest::SyncChanged.(Time.current)

    assert_equal %w[pr_1 pr_2], Github::PullRequest.order(:id).pluck(:node_id)
    pr = Github::PullRequest.find(pr.id)
    assert_equal 1, pr.number
    assert_equal 'New title', pr.title
    assert_equal :merged, pr.state
    assert_equal 'exercism/ruby', pr.repo
    assert_equal 'author', pr.author_username
    assert_equal 'merger', pr.merged_by_username
    assert_equal data.keys, pr.data.keys
    assert_equal ['reviewer'], pr.reviews.pluck(:reviewer_username)
  end

  test "awards reputation only for changed pull requests" do
    author = create :user, github_username: 'author'
    merger = create :user, github_username: 'merger'
    reviewer = create :user, github_username: 'reviewer'
    create :github_organization_member, username: 'reviewer'
    create :github_pull_request, :random, author_username: 'author'
    Github::PullRequest::RetrieveChanged.stubs(:call).returns([pull_request_data(1)])

    perform_enqueued_jobs { Github::PullRequest::SyncChanged.(Time.current) }

    assert_equal 1, User::ReputationTokens::CodeContributionToken.where(user: author).size
    assert_equal 1, User::ReputationTokens::CodeMergeToken.where(user: merger).size
    assert_equal 1, User::ReputationTokens::CodeReviewToken.where(user: reviewer).size
  end

  test "does not award reputation for open pull requests" do
    Github::PullRequest::RetrieveChanged.stubs(:call).returns([pull_request_data(1, state: 'open', action: 'opened')])

    User::ReputationToken::AwardForPullRequest.expects(:defer).never

    Github::PullRequest::SyncChanged.(Time.current)
  end

  test "starts from the last full sync, then from the last successful sync" do
    Github::PullRequest::RetrieveChanged.expects(:call).with(Time.utc(2026, 12, 21, 0)).returns([])
    Github::PullRequest::SyncChanged.(Time.utc(2026, 12, 23, 1))

    Github::PullRequest::RetrieveChanged.expects(:call).with(Time.utc(2026, 12, 23, 0)).returns([])
    Github::PullRequest::SyncChanged.(Time.utc(2026, 12, 24, 1))
  end

  test "starts from the same time again if retrieving fails" do
    Github::PullRequest::RetrieveChanged.expects(:call).with(Time.utc(2026, 12, 21, 0)).raises(RuntimeError).twice

    2.times do
      assert_raises(RuntimeError) { Github::PullRequest::SyncChanged.(Time.current) }
    end
  end

  test "syncs the other pull requests if one fails, then starts from the same time again" do
    Github::PullRequest::RetrieveChanged.expects(:call).with(Time.utc(2026, 12, 21, 0)).
      returns([pull_request_data(1, number: nil), pull_request_data(2)]).twice
    Sentry.expects(:capture_exception).twice

    2.times { Github::PullRequest::SyncChanged.(Time.current) }

    assert_equal ['pr_2'], Github::PullRequest.pluck(:node_id)
  end

  private
  def pull_request_data(number, **attributes)
    {
      action: 'closed',
      author_username: 'author',
      url: "https://api.github.com/repos/exercism/ruby/pulls/#{number}",
      html_url: "https://github.com/exercism/ruby/pull/#{number}",
      labels: [],
      state: 'merged',
      node_id: "pr_#{number}",
      number:,
      title: 'The cat sat on the mat',
      repo: 'exercism/ruby',
      created_at: Time.utc(2026, 12, 20),
      closed_at: Time.utc(2026, 12, 21),
      merged: true,
      merged_at: Time.utc(2026, 12, 21),
      merged_by_username: 'merger',
      reviews: [{ node_id: "review_#{number}", submitted_at: Time.utc(2026, 12, 20), reviewer_username: 'reviewer' }]
    }.merge(attributes)
  end
end

require "test_helper"

class Task::RetrievePendingItemsTest < ActiveSupport::TestCase
  test "lists the pending items of every kind, the earliest first" do
    issue = create :github_issue, :random
    pull_request = create :github_pull_request, :random
    thread = create :forum_thread
    create :github_issue, :random
    issue.record_activity!(Time.utc(2026, 12, 3))
    pull_request.record_activity!(Time.utc(2026, 12, 1))
    thread.record_activity!(Time.utc(2026, 12, 2))

    items = Task::RetrievePendingItems.()

    assert_equal [pull_request, thread, issue], items.to_a
    assert_equal 3, items.total_count
  end

  test "pages" do
    issues = Array.new(3) { |i| create(:github_issue, :random).tap { |issue| issue.record_activity!(Time.utc(2026, 12, i + 1)) } }

    second_page = Task::RetrievePendingItems.(page: 2, per_page: 2)

    assert_equal [issues.last], second_page.to_a
    assert_equal 2, second_page.total_pages
  end
end

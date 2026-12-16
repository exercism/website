require "test_helper"

class Task::SerializeForViewerTest < ActiveSupport::TestCase
  test "serializes the items the viewer can open, the people and the pending activity" do
    ruby = create :track, slug: "ruby", title: "Ruby"
    viewer = create :user
    alice = create :user, handle: "alice"
    bob = create :user, handle: "bob"
    task = create :task, title: "Add Yacht"
    issue = create :github_issue, :random, repo: "exercism/ruby", title: "Yacht is missing"
    thread = create :forum_thread, title: "Yacht?", category: :programming
    hidden = create :github_pull_request, :random, private_repo: true
    [issue, thread, hidden].each { |item| Task::LinkItem.(task, item) }
    Task::UpdatePeople.(task, waiting_on: [alice], contributors: [bob])
    Task::Watch.(task, viewer)
    issue.record_activity!(Time.utc(2026, 12, 1, 10))
    thread.record_activity!(Time.utc(2026, 12, 2, 10))
    hidden.record_activity!(Time.utc(2026, 11, 1, 10))
    Task::MarkItemHandled.(thread, thread.reload.last_activity_at)

    serialized = Task::SerializeForViewer.([task], viewer).first

    assert_equal "Add Yacht", serialized[:title]
    assert_equal [
      {
        type: "github_issue", title: "Yacht is missing", url: issue.github_url, repo: "exercism/ruby",
        number: issue.number, state: "open", track: Forum::SerializeTrack.(ruby), is_pending: true
      },
      {
        type: "forum_thread", title: "Yacht?", url: Exercism::Routes.forum_thread_url(thread.slug, thread),
        category: thread.category.name, track: nil, is_pending: false
      }
    ], serialized[:items]
    assert_equal [{ handle: "alice", avatar_url: alice.avatar_url }], serialized[:waiting_on]
    assert_equal [{ handle: "bob", avatar_url: bob.avatar_url }], serialized[:contributors]
    assert_equal "2026-12-01T10:00:00Z", serialized[:pending_since]
    assert_equal({ is_watching: true }, serialized[:viewer_state])
  end

  test "has no viewer state for a signed-out visitor" do
    task = create :task
    Task::LinkItem.(task, create(:github_issue, :random))

    assert_nil Task::SerializeForViewer.([task], nil).first[:viewer_state]
  end
end

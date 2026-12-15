require "test_helper"

class Contributing::TasksControllerTest < ActionDispatch::IntegrationTest
  test "anyone can see the tasks" do
    task = create :task, title: "Add Yacht"
    Task::LinkItem.(task, create(:github_issue, :random, repo: "exercism/ruby"))

    get contributing_tasks_path

    assert_response :ok
    assert_inertia_component "Contributing/Tasks/Index"
    assert_equal(["Add Yacht"], inertia.props[:tasks][:results].map { |t| t[:title] })
    assert_nil inertia.props[:counts]
    assert_nil inertia.props[:viewer]
    assert_equal ["exercism/ruby"], inertia.props[:choices][:repos]
    assert_equal "Tasks", inertia.props[:meta][:title]
  end

  test "a signed-in user sees their counts and lists" do
    sign_in!
    waiting = create :task
    Task::LinkItem.(waiting, create(:github_issue, :random))
    Task::UpdatePeople.(waiting, waiting_on: [@current_user])
    other = create :task
    Task::LinkItem.(other, create(:github_issue, :random))

    get contributing_tasks_path(mine: "waiting_on")

    assert_response :ok
    assert_equal([waiting.uuid], inertia.props[:tasks][:results].map { |t| t[:uuid] })
    assert_equal({ waitingOn: 1, contributed: 0, watching: 1, all: 2 }, inertia.props[:counts].symbolize_keys)
    assert_equal "waiting_on", inertia.props[:filters][:mine].to_s
  end

  test "a signed-out visitor's own lists need sign in" do
    get contributing_tasks_path(mine: "watching")

    assert_redirected_to new_user_session_path
  end

  test "filters by person, repo and track" do
    ruby = create :track, slug: "ruby"
    alice = create :user, handle: "alice"
    task = create :task
    Task::LinkItem.(task, create(:github_issue, :random, repo: "exercism/ruby"))
    Task::UpdatePeople.(task, waiting_on: [alice])
    other = create :task
    Task::LinkItem.(other, create(:github_issue, :random, repo: "exercism/python"))

    get contributing_tasks_path(waiting_on: "alice", person: "alice", repo: "exercism/ruby", track: "ruby")

    assert_equal([task.uuid], inertia.props[:tasks][:results].map { |t| t[:uuid] })
    assert_equal({ mine: nil, waitingOn: "alice", person: "alice", repo: "exercism/ruby", track: ruby.slug },
      inertia.props[:filters].symbolize_keys)
  end
end

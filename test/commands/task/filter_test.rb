require "test_helper"

class Task::FilterTest < ActiveSupport::TestCase
  test "lists the tasks with an item the user can open" do
    public_task = task_with(create(:github_issue, :random))
    private_task = task_with(create(:github_issue, :random, private_repo: true))
    mixed_task = task_with(create(:github_pull_request, :random), create(:github_pull_request, :random, private_repo: true))
    create :task

    assert_equal_arrays [public_task, mixed_task], Task::Filter.(user: create(:user)).to_a
    refute_includes Task::Filter.(user: nil).to_a, private_task
  end

  test "hides forum threads the user can't see" do
    moderators_thread = create :forum_thread, category: :building_moderators
    task = task_with(moderators_thread)

    assert_empty Task::Filter.(user: create(:user)).to_a
    assert_equal [task], Task::Filter.(user: create(:user, roles: [:moderator])).to_a
  end

  test "lists the user's own tasks" do
    user = create :user
    waiting = task_with(create(:github_issue, :random))
    contributed = task_with(create(:github_issue, :random))
    watched = task_with(create(:github_issue, :random))
    task_with(create(:github_issue, :random))
    Task::UpdatePeople.(waiting, waiting_on: [user])
    TaskPerson.create!(task: contributed, user:, role: :contributor)
    Task::Watch.(watched, user)

    assert_equal [waiting], Task::Filter.(user:, mine: :waiting_on).to_a
    assert_equal [contributed], Task::Filter.(user:, mine: :contributed).to_a
    assert_equal_arrays [waiting, watched], Task::Filter.(user:, mine: :watching).to_a
  end

  test "filters by who the tasks are waiting on and by person" do
    alice = create :user
    waiting = task_with(create(:github_issue, :random))
    contributed = task_with(create(:github_issue, :random))
    task_with(create(:github_issue, :random))
    Task::UpdatePeople.(waiting, waiting_on: [alice])
    Task::UpdatePeople.(contributed, contributors: [alice])

    assert_equal [waiting], Task::Filter.(waiting_on: alice).to_a
    assert_equal_arrays [waiting, contributed], Task::Filter.(person: alice).to_a
  end

  test "filters by repo and track" do
    ruby = create :track, slug: "ruby", title: "Ruby"
    in_repo = task_with(create(:github_issue, :random, repo: "exercism/ruby"))
    in_tooling = task_with(create(:github_pull_request, :random, repo: "exercism/ruby-test-runner"))
    in_thread = task_with(create(:forum_thread, track: ruby))
    task_with(create(:github_issue, :random, repo: "exercism/python"))

    assert_equal [in_repo], Task::Filter.(repo: "exercism/ruby").to_a
    assert_equal_arrays [in_repo, in_tooling, in_thread], Task::Filter.(track: ruby).to_a
  end

  private
  def task_with(*items) = create(:task).tap { |task| items.each { |item| Task::LinkItem.(task, item) } }
end

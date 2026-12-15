require "test_helper"

class Task::UpdatePeopleTest < ActiveSupport::TestCase
  test "replaces who the task is waiting on" do
    task = create :task
    old = create :user
    kept = create :user
    added = create :user
    Task::UpdatePeople.(task, waiting_on: [old, kept])

    Task::UpdatePeople.(task, waiting_on: [kept, added])

    assert_equal_arrays [kept, added], task.reload.waiting_on
  end

  test "adds to the contributors" do
    task = create :task
    first = create :user
    second = create :user
    Task::UpdatePeople.(task, contributors: [first])

    Task::UpdatePeople.(task, contributors: [second])

    assert_equal_arrays [first, second], task.reload.contributors
  end

  test "leaves a list that isn't given" do
    task = create :task
    waiting = create :user
    Task::UpdatePeople.(task, waiting_on: [waiting])

    Task::UpdatePeople.(task, contributors: [create(:user)])

    assert_equal [waiting], task.reload.waiting_on
  end

  test "an empty list clears who the task is waiting on" do
    task = create :task
    Task::UpdatePeople.(task, waiting_on: [create(:user)])

    Task::UpdatePeople.(task, waiting_on: [])

    assert_empty task.reload.waiting_on
  end

  test "everyone added starts watching, apart from anyone who unwatched" do
    task = create :task
    waiting = create :user
    contributor = create :user
    unwatched = create :user
    Task::Unwatch.(task, unwatched)

    Task::UpdatePeople.(task, waiting_on: [waiting, unwatched], contributors: [contributor])

    assert_equal_arrays [waiting.id, contributor.id], task.watches.watching.pluck(:user_id)
    refute TaskWatch.find_by(task:, user: unwatched).watching
  end
end

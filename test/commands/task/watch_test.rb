require "test_helper"

class Task::WatchTest < ActiveSupport::TestCase
  test "watches and unwatches a task" do
    task = create :task
    user = create :user

    Task::Watch.(task, user)
    assert TaskWatch.find_by(task:, user:).watching

    Task::Unwatch.(task, user)
    refute TaskWatch.find_by(task:, user:).watching

    Task::Watch.(task, user)
    assert TaskWatch.find_by(task:, user:).watching
    assert_equal 1, TaskWatch.count
  end
end

require "test_helper"

class Task::RetrieveTest < ActiveSupport::TestCase
  test "lists the tasks with the latest activity first" do
    older = task_with(create(:github_issue, :random, last_activity_at: 2.days.ago))
    newer = task_with(create(:forum_thread, last_activity_at: 1.hour.ago))
    quiet = task_with(create(:github_pull_request, :random))

    assert_equal [newer, older, quiet], Task::Retrieve.().to_a
  end

  test "ignores activity on items the user can't open" do
    shown = task_with(create(:github_issue, :random, last_activity_at: 2.days.ago))
    hidden_activity = task_with(
      create(:github_issue, :random, last_activity_at: 3.days.ago),
      create(:github_issue, :random, private_repo: true, last_activity_at: 1.hour.ago)
    )

    assert_equal [shown, hidden_activity], Task::Retrieve.().to_a
  end

  test "pages" do
    create_list(:task, 2).each { |task| Task::LinkItem.(task, create(:github_issue, :random)) }

    tasks = Task::Retrieve.(page: 2)

    assert_empty tasks.to_a
    assert_equal 2, tasks.total_count
  end

  private
  def task_with(*items) = create(:task).tap { |task| items.each { |item| Task::LinkItem.(task, item) } }
end

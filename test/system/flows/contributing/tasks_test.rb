require "application_system_test_case"

module Flows
  module Contributing
    class TasksTest < ApplicationSystemTestCase
      include CapybaraHelpers

      test "anyone sees the tasks, with what is waiting on whom" do
        alice = create :user, handle: "alice"
        task = create :task, title: "Add Yacht to the Ruby track"
        issue = create :github_issue, :random, repo: "exercism/ruby", title: "Add the Yacht exercise"
        Task::LinkItem.(task, issue)
        Task::UpdatePeople.(task, waiting_on: [alice])
        issue.record_activity!(10.minutes.ago)

        use_capybara_host do
          visit contributing_tasks_path

          assert_text "Add Yacht to the Ruby track"
          assert_text "exercism/ruby##{issue.number}"
          assert_text "Add the Yacht exercise"
          assert_text "alice"
          assert_text "New activity 10 minutes ago"
        end
      end

      test "a signed-in user sees what is waiting on them and watches a task" do
        user = create :user
        waiting = create :task, title: "Review the new exercise"
        Task::LinkItem.(waiting, create(:github_pull_request, :random))
        Task::UpdatePeople.(waiting, waiting_on: [user])
        other = create :task, title: "Fix the test runner"
        Task::LinkItem.(other, create(:github_issue, :random))

        use_capybara_host do
          sign_in!(user)
          visit contributing_tasks_path(mine: "waiting_on")

          assert_text "Review the new exercise"
          assert_no_text "Fix the test runner"

          visit contributing_tasks_path
          within("[data-task-uuid='#{other.uuid}']") { find("button[aria-pressed='false']").click }

          assert_text "You are watching “Fix the test runner”"
          assert TaskWatch.watching.exists?(task: other, user:)
        end
      end
    end
  end
end

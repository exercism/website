require "test_helper"

class NudgeUsersToRequestMentoringJobTest < ActiveJob::TestCase
  test "nudges a student about their latest iterated track" do
    ruby = create :track, slug: :ruby
    javascript = create :track, slug: :javascript
    user = create :user
    create :iteration, created_at: 25.hours.ago, solution: create(:practice_solution, track: javascript, user:, status: :iterated)
    create :iteration, created_at: 25.hours.ago, solution: create(:practice_solution, track: ruby, user:, status: :completed)

    NudgeUsersToRequestMentoringJob.perform_now

    notification = User::Notifications::NudgeToRequestMentoringNotification.sole
    assert_equal user, notification.user
    assert_equal ruby, notification.track
  end

  test "only nudges for iterations between 27 and 24 hours old" do
    freeze_time do
      oldest_in_window = create :iteration, created_at: 27.hours.ago, solution: create(:practice_solution)
      newest_in_window = create :iteration, created_at: 24.hours.ago - 1.second, solution: create(:practice_solution)

      # Too recent
      create :iteration, created_at: 24.hours.ago, solution: create(:practice_solution)
      create :iteration, created_at: 5.minutes.ago, solution: create(:practice_solution)

      # Too old
      create :iteration, created_at: 27.hours.ago - 1.second, solution: create(:practice_solution)
      create :iteration, created_at: 2.days.ago, solution: create(:practice_solution)

      NudgeUsersToRequestMentoringJob.perform_now

      assert_equal [oldest_in_window.user.id, newest_in_window.user.id].sort,
        User::Notifications::NudgeToRequestMentoringNotification.pluck(:user_id).sort
    end
  end

  test "does not nudge for hello-world or concept solutions" do
    create :iteration, created_at: 25.hours.ago, solution: create(:hello_world_solution)
    create :iteration, created_at: 25.hours.ago, solution: create(:concept_solution)

    NudgeUsersToRequestMentoringJob.perform_now

    assert_equal 0, User::Notifications::NudgeToRequestMentoringNotification.count
  end

  test "does not nudge students who have ever requested mentoring" do
    user = create :user
    create :iteration, created_at: 25.hours.ago, solution: create(:practice_solution, user:)

    # The request is on a different, older solution
    create :mentor_request, solution: create(:practice_solution, user:), created_at: 1.year.ago

    User::Notification::Create.expects(:call).never

    NudgeUsersToRequestMentoringJob.perform_now
  end

  test "does not consider students who have already been nudged" do
    user = create :user
    solution = create(:practice_solution, user:)
    create(:iteration, created_at: 25.hours.ago, solution:)
    create :nudge_to_request_mentoring_notification, user:, track: solution.track

    # The query filters these students out, so the job never calls the notification command for them
    User::Notification::Create.expects(:call).never

    NudgeUsersToRequestMentoringJob.perform_now
  end
end

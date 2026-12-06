class NudgeUsersToRequestMentoringJob < ApplicationJob
  queue_as :notifications

  def perform
    User.where(id: user_ids).find_each do |user|
      track = PracticeSolution.where(user:).where.not(status: :started).
        joins(:exercise).where.not('exercises.slug': 'hello-world').
        last.track

      User::Notification::Create.(
        user,
        :nudge_to_request_mentoring,
        track:
      )
    end
  end

  private
  def user_ids
    # Don't change this without actively benchmarking it on bastion.
    # Things that logically feel like they should make it faster often don't.
    # At time of writing it takes 3ms warm and 140ms cold on Postgres.
    # Write each filter as NOT EXISTS so Postgres can use an index.
    # NOT IN (subquery) made it scan every solution, which took 9-18s.
    Iteration.joins(:solution).
      where(iterations: { created_at: iterated_window }).

      # Don't include Concept Exercises as we don't nudge on those
      where(solutions: { type: 'PracticeSolution' }).

      # Don't include hello-world
      where("NOT EXISTS (#{hello_world_sql})").

      # Not for students who have ever requested mentoring
      where("NOT EXISTS (#{mentor_request_sql})").

      # Each student only gets this nudge once
      where("NOT EXISTS (#{existing_nudge_sql})").

      # Just the user ids
      distinct.pluck('solutions.user_id')
  end

  # Iterated over a day ago (give time to request manually).
  # This runs hourly, so the 3-hour window still covers an iteration if two runs in a row are missed.
  def iterated_window
    now = Time.current
    (now - 1.day - 3.hours)...(now - 1.day)
  end

  def hello_world_sql
    Exercise.where('exercises.id = solutions.exercise_id').
      where(slug: 'hello-world').
      select('1').to_sql
  end

  def mentor_request_sql
    Mentor::Request.where('mentor_requests.student_id = solutions.user_id').
      select('1').to_sql
  end

  def existing_nudge_sql
    User::Notifications::NudgeToRequestMentoringNotification.
      where('user_notifications.user_id = solutions.user_id').
      select('1').to_sql
  end
end

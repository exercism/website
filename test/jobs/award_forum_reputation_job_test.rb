require "test_helper"

class AwardForumReputationJobTest < ActiveJob::TestCase
  test "queues a job for each thread that is waiting for reputation" do
    answered = create :forum_thread, last_posted_at: 1.hour.ago
    answered.update!(resolution_post: create(:forum_post, thread: answered, number: 2))
    quiet = create :forum_thread, last_posted_at: 8.days.ago
    create :forum_thread, last_posted_at: 6.days.ago
    create :forum_thread, last_posted_at: 8.days.ago, reputation_awarded: true

    AwardForumReputationJob.perform_now

    assert_enqueued_with(job: AwardForumThreadReputationJob, args: [answered])
    assert_enqueued_with(job: AwardForumThreadReputationJob, args: [quiet])
    assert_enqueued_jobs 2, only: AwardForumThreadReputationJob
    assert_in_delta Time.current, quiet.reload.reputation_queued_at, 5
  end

  test "queues a thread again only once a day has passed" do
    create :forum_thread, last_posted_at: 8.days.ago, reputation_queued_at: 1.hour.ago
    stale = create :forum_thread, last_posted_at: 8.days.ago, reputation_queued_at: 25.hours.ago

    AwardForumReputationJob.perform_now

    assert_enqueued_with(job: AwardForumThreadReputationJob, args: [stale])
    assert_enqueued_jobs 1, only: AwardForumThreadReputationJob
  end
end

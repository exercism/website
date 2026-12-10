require "test_helper"

class AwardForumReputationJobTest < ActiveJob::TestCase
  test "awards reputation for each thread that is waiting for it" do
    answered = create :forum_thread, last_posted_at: 1.hour.ago
    answered.update!(resolution_post: create(:forum_post, thread: answered, number: 2))
    quiet = create :forum_thread, last_posted_at: 8.days.ago
    create :forum_thread, last_posted_at: 6.days.ago
    create :forum_thread, last_posted_at: 8.days.ago, reputation_awarded: true
    create :forum_thread, last_posted_at: 8.days.ago, deleted_at: Time.current

    Forum::Thread::AwardReputation.expects(:call).with(answered)
    Forum::Thread::AwardReputation.expects(:call).with(quiet)

    AwardForumReputationJob.perform_now
  end
end

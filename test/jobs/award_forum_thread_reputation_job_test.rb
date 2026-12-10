require "test_helper"

class AwardForumThreadReputationJobTest < ActiveJob::TestCase
  test "scores the thread" do
    thread = create :forum_thread
    Forum::Thread::AwardReputation.expects(:call).with(thread)

    AwardForumThreadReputationJob.perform_now(thread)
  end

  test "lets Sidekiq retry a few times" do
    assert_equal 5, AwardForumThreadReputationJob.get_sidekiq_options["retry"]
  end
end

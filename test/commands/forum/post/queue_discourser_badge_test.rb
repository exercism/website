require "test_helper"

class Forum::Post::QueueDiscourserBadgeTest < ActiveSupport::TestCase
  test "queues the badge once the transaction commits" do
    user = create :user

    ActiveRecord::Base.transaction do
      Forum::Post::QueueDiscourserBadge.(user)
      assert_no_enqueued_jobs only: AwardBadgeJob
    end

    assert_enqueued_jobs 1, only: AwardBadgeJob
  end
end

require "test_helper"

class Forum::Post::HandleAuthorModerationStatusChangeTest < ActiveSupport::TestCase
  test "does nothing for a change that doesn't involve purgatory or disabling" do
    user = create :user, moderation_status: :approved
    create(:forum_post, user:)

    Forum::Thread::UpdateVisibilities.expects(:call).never

    Forum::Post::HandleAuthorModerationStatusChange.(user, from: :none)
  end

  test "disabling an author works out the counts of every thread they posted in, later" do
    user = create :user
    post = create(:forum_post, user:)
    user.update_column(:moderation_status, :disabled)

    assert_enqueued_jobs 1, only: MandateJob do
      Forum::Post::HandleAuthorModerationStatusChange.(user, from: :none)
    end
    assert_enqueued_with(job: MandateJob, args: ["Forum::Thread::UpdateCounts", post.thread])
  end

  test "an author gets the Discourser badge when they come out of purgatory" do
    create :user, :system
    user = create :user
    create(:forum_post, user:)
    Moderation::UpdateUserStatus.(user, :purgatory, User.system_user)
    perform_enqueued_jobs
    refute user.reload.has_badge?(:discourser)

    Moderation::UpdateUserStatus.(user, :approved, create(:user, roles: [:moderator]))
    perform_enqueued_jobs
    assert user.reload.has_badge?(:discourser)
  end
end

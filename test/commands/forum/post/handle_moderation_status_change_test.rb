require "test_helper"

class Forum::Post::HandleModerationStatusChangeTest < ActiveSupport::TestCase
  test "a rejected reply is deleted" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create :forum_post, thread:, moderation_status: :flagged

    Moderation::UpdateContentStatus.(reply, :rejected, actor: create(:user, roles: [:moderator]))

    refute Forum::Post.exists?(reply.id)
  end

  test "showing a reply works the thread's counts out again" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create :forum_post, thread:, moderation_status: :unclassified
    assert_equal 1, thread.reload.posts_count

    Moderation::UpdateContentStatus.(reply, :checked)

    assert_equal 2, thread.reload.posts_count
  end

  test "a trusted author gets the Discourser badge for their first post" do
    user = create :user, moderation_status: :approved
    thread = create :forum_thread

    Forum::Post::Create.(thread, user, "My first post")
    perform_enqueued_jobs

    assert user.reload.has_badge?(:discourser)
  end

  test "an untrusted author gets the Discourser badge once Jev passes their post" do
    user = create :user
    thread = create :forum_thread
    post = create :forum_post, thread:, user:, moderation_status: :unclassified

    Moderation::UpdateContentStatus.(post, :unchecked_presume_unsafe)
    perform_enqueued_jobs
    refute user.reload.has_badge?(:discourser)

    Moderation::UpdateContentStatus.(post, :checked)
    perform_enqueued_jobs
    assert user.reload.has_badge?(:discourser)
  end

  test "a rejected post doesn't give the Discourser badge" do
    user = create :user
    thread = create :forum_thread
    create(:forum_post, thread:)
    post = create :forum_post, thread:, user:, moderation_status: :flagged

    Moderation::UpdateContentStatus.(post, :rejected, actor: create(:user, roles: [:moderator]))
    perform_enqueued_jobs

    refute user.reload.has_badge?(:discourser)
  end

  test "the Discourser badge is queued only until the author has it" do
    user = create :user
    create :user_acquired_badge, user:, badge: create(:discourser_badge)
    post = create :forum_post, user:, moderation_status: :unclassified

    assert_no_enqueued_jobs(only: AwardBadgeJob) do
      Moderation::UpdateContentStatus.(post, :skipped)
    end
  end
end

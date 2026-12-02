require "test_helper"

class Moderation::DecideContentTest < ActiveSupport::TestCase
  setup do
    create :user, :system
    @moderator = create :user, roles: [:moderator]
    @post = create :mentor_discussion_post, author: create(:user, roles: [])
    Moderation::FlagDiscussionPost.(@post, source: :jev, reason: "Spam")
  end

  test "approving resolves the items, logs the action and sends held notifications" do
    notification = create :mentor_replied_to_discussion_notification, user: @post.discussion.student,
      params: { discussion_post: @post }
    User::Notification::Activate.(notification)
    assert notification.reload.pending?

    Moderation::ApproveDiscussionPost.(@post, @moderator, reason: "Fine")

    assert @post.reload.moderation_approved?
    item = ModerationItem.where(subject: @post).first
    assert_equal ["resolved", "approved", @moderator], [item.state, item.resolution, item.resolved_by]
    action = ModerationAction.last
    assert_equal [@moderator, "content_approved", @post, "Fine"], [action.actor, action.action, action.subject, action.reason]
    assert notification.reload.pending?, "the author is still in purgatory"
  end

  test "rejecting keeps the post and resolves the items" do
    Moderation::RejectDiscussionPost.(@post, @moderator)

    assert @post.reload.moderation_rejected?
    assert_equal "rejected", ModerationItem.where(subject: @post).first.resolution
    assert_equal "content_rejected", ModerationAction.last.action
    refute @post.visible_to?(create(:user))
  end

  test "dismissing the only item puts the content back to none" do
    item = ModerationItem.where(subject: @post).first

    Moderation::DismissItem.(item, @moderator)

    assert @post.reload.moderation_none?
    assert_equal ["dismissed", @moderator], [item.reload.state, item.resolved_by]
    assert_equal "dismissed", ModerationAction.last.action
  end

  test "dismissing one of two items keeps the content flagged" do
    Moderation::CreateItem.(@post, @post.author, :report, reason: "Rude", reporter: create(:user))

    Moderation::DismissItem.(ModerationItem.where(subject: @post).first, @moderator)

    assert @post.reload.moderation_flagged?
  end

  test "dismissing a user item leaves the user as they are" do
    user = create :user, roles: []
    item = Moderation::CreateItem.(user, user, :jev, reason: "Odd")

    Moderation::DismissItem.(item, @moderator)

    assert item.reload.state_dismissed?
    assert user.reload.moderation_none?
  end
end

require "test_helper"

class Moderation::SetContentStatusTest < ActiveSupport::TestCase
  setup do
    create :user, :system
    @moderator = create :user, roles: [:moderator]
    @post = create :mentor_discussion_post, author: create(:user, roles: [])
    Moderation::FlagContent.(@post, source: :jev, reason: "Spam")
  end

  test "approving resolves the items, logs the action and keeps notifications held while the author is in purgatory" do
    notification = create :mentor_replied_to_discussion_notification, user: @post.discussion.student,
      params: { discussion_post: @post }
    User::Notification::Activate.(notification)
    assert notification.reload.pending?

    Moderation::SetContentStatus.(@post, :approved, @moderator, reason: "Fine")

    assert @post.reload.moderation_approved?
    item = ModerationItem.where(subject: @post).first
    assert_equal ["resolved", "approved", @moderator], [item.state, item.resolution, item.resolved_by]
    action = ModerationAction.last
    assert_equal [@moderator, "content_approved", @post, "Fine"], [action.actor, action.action, action.subject, action.reason]
    assert notification.reload.pending?, "the author is still in purgatory"
  end

  test "approving sends held notifications when the author is not in purgatory" do
    post = create :mentor_discussion_post, moderation_status: :flagged
    notification = create :mentor_replied_to_discussion_notification, params: { discussion_post: post }
    User::Notification::Activate.(notification)
    assert notification.reload.pending?

    Moderation::SetContentStatus.(post, :approved, @moderator)

    assert notification.reload.unread?
  end

  test "rejecting keeps the post, resolves the items and keeps notifications held" do
    notification = create :mentor_replied_to_discussion_notification, params: { discussion_post: @post }

    Moderation::SetContentStatus.(@post, :rejected, @moderator)

    assert @post.reload.moderation_rejected?
    assert_equal "rejected", ModerationItem.where(subject: @post).first.resolution
    assert_equal "content_rejected", ModerationAction.last.action
    assert notification.reload.pending?
    refute @post.visible_to?(create(:user))
  end

  test "writes the status without changing updated_at" do
    updated_at = @post.reload.updated_at

    travel_to(1.hour.from_now) { Moderation::SetContentStatus.(@post, :approved, @moderator) }

    assert_equal updated_at, @post.reload.updated_at
    assert @post.moderation_approved?
  end

  test "setting checked sends held notifications without logging an action" do
    post = create :mentor_discussion_post, moderation_status: :unchecked_presume_unsafe
    notification = create :mentor_replied_to_discussion_notification, params: { discussion_post: post }
    User::Notification::Activate.(notification)
    assert notification.reload.pending?

    assert_no_difference -> { ModerationAction.count } do
      Moderation::SetContentStatus.(post, :checked, @moderator)
    end

    assert post.reload.moderation_checked?
    assert notification.reload.unread?
  end

  test "rejects an unknown status" do
    assert_raises(ArgumentError) { Moderation::SetContentStatus.(@post, :banned, @moderator) }
  end

  test "dismissing the only item marks the content as checked" do
    item = ModerationItem.where(subject: @post).first

    Moderation::DismissItem.(item, @moderator)

    assert @post.reload.moderation_checked?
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

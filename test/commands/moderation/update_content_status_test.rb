require "test_helper"

class Moderation::UpdateContentStatusTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  setup do
    create :user, :system
    @moderator = create :user, roles: [:moderator]
    @post = create :mentor_discussion_post, author: create(:user, roles: [])
    Moderation::Flag.(@post.content_markdown, @post.author, jev_flagged, record: @post)
  end

  test "approving dismisses the items and logs the action" do
    Moderation::UpdateContentStatus.(@post, :approved, actor: @moderator, reason: "Fine")

    assert @post.reload.moderation_approved?
    item = ModerationItem.where(subject: @post).first
    assert_equal ["dismissed", @moderator], [item.state, item.resolved_by]
    action = ModerationAction.last
    assert_equal [@moderator, "content_approved", @post, "Fine"], [action.actor, action.action, action.subject, action.reason]
  end

  test "approving sends held notifications when the author is not in purgatory" do
    post = create :mentor_discussion_post, moderation_status: :flagged
    notification = create :mentor_replied_to_discussion_notification, params: { discussion_post: post }
    User::Notification::Activate.(notification)
    assert notification.reload.pending?

    Moderation::UpdateContentStatus.(post, :approved, actor: @moderator)
    perform_notification_activations

    assert notification.reload.unread?
  end

  test "rejecting keeps the post, resolves the items and keeps notifications held" do
    notification = create :mentor_replied_to_discussion_notification, params: { discussion_post: @post }

    Moderation::UpdateContentStatus.(@post, :rejected, actor: @moderator)

    assert @post.reload.moderation_rejected?
    assert_equal "rejected", ModerationItem.where(subject: @post).first.resolution
    assert_equal "content_rejected", ModerationAction.last.action
    assert notification.reload.pending?
    refute @post.visible_to?(create(:user))
  end

  test "writes the status without changing updated_at" do
    updated_at = @post.reload.updated_at

    travel_to(1.hour.from_now) { Moderation::UpdateContentStatus.(@post, :approved, actor: @moderator) }

    assert_equal updated_at, @post.reload.updated_at
    assert @post.moderation_approved?
  end

  test "while the author is disabled, a new status is kept for when they are enabled" do
    Moderation::UpdateUserStatus.(@post.author, :disabled, @moderator)

    Moderation::UpdateContentStatus.(@post.reload, :approved, actor: @moderator)

    assert @post.reload.moderation_author_disabled?
    Moderation::UpdateUserStatus.(@post.author, :none, @moderator)
    assert @post.reload.moderation_approved?
  end

  test "setting checked sends held notifications without logging an action" do
    post = create :mentor_discussion_post, moderation_status: :unchecked_presume_unsafe
    notification = create :mentor_replied_to_discussion_notification, params: { discussion_post: post }
    User::Notification::Activate.(notification)
    assert notification.reload.pending?

    assert_no_difference -> { ModerationAction.count } do
      Moderation::UpdateContentStatus.(post, :checked, actor: @moderator)
    end
    perform_notification_activations

    assert post.reload.moderation_checked?
    assert notification.reload.unread?
  end

  test "a status that is not logged needs no actor and no system user" do
    post = create :mentor_discussion_post, moderation_status: :unclassified
    User.expects(:system_user).never

    Moderation::UpdateContentStatus.(post, :unchecked_presume_safe)

    assert post.reload.moderation_unchecked_presume_safe?
  end

  test "logs the system user when no actor is given" do
    post = create :mentor_discussion_post, moderation_status: :unchecked_presume_safe

    Moderation::UpdateContentStatus.(post, :flagged)

    assert_equal [User.system_user, "content_flagged"], [ModerationAction.last.actor, ModerationAction.last.action]
  end

  test "rejects an unknown status" do
    assert_raises(ArgumentError) { Moderation::UpdateContentStatus.(@post, :banned, actor: @moderator) }
  end

  test "approving dismisses every open item" do
    Moderation::CreateReviewItem.(@post, @post.author, report_cause)

    Moderation::UpdateContentStatus.(@post, :approved, actor: @moderator)

    assert_equal %w[dismissed dismissed], ModerationItem.where(subject: @post).map(&:state)
    assert @post.reload.moderation_approved?
  end

  test "dismissing a user item leaves the user as they are" do
    user = create :user, roles: []
    item = Moderation::CreateReviewItem.(user, user, jev_flagged)

    Moderation::DismissItem.(item, @moderator)

    assert item.reload.state_dismissed?
    assert user.reload.moderation_none?
  end

  test "tells the moderation pages when a post is flagged, approved or rejected" do
    comment = create :solution_comment

    %i[flagged approved rejected].each do |status|
      assert_broadcasts(ModeratorsChannel::STREAM, 1) { Moderation::UpdateContentStatus.(comment, status) }
    end
  end

  test "sends the moderation pages nothing for the statuses of the Jev check" do
    comment = create :solution_comment

    %i[unchecked_presume_unsafe unchecked_presume_safe checked skipped].each do |status|
      assert_no_broadcasts(ModeratorsChannel::STREAM) { Moderation::UpdateContentStatus.(comment, status) }
    end
  end
end

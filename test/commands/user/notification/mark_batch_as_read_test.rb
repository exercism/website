require 'test_helper'

class User::Notifications::MarkBatchAsReadTest < ActiveSupport::TestCase
  test "clears all notifications for user" do
    user = create :user
    notification = create(:notification, user:)
    other_notification = create(:notification, user:)
    other_persons_notification = create :notification

    User::Notification::MarkBatchAsRead.(user, [notification.uuid, other_persons_notification.uuid])

    assert notification.reload.read?
    refute other_notification.reload.read?
    refute other_persons_notification.reload.read?
  end

  test "broadcasts message" do
    user = create :user
    notification = create(:notification, user:)
    NotificationsChannel.expects(:broadcast_changed!).with(user)

    User::Notification::MarkBatchAsRead.(user, [notification.uuid])
  end

  test "does not broadcast if none were changed" do
    user = create :user
    notification = create :notification, user:, status: :read
    NotificationsChannel.expects(:broadcast_changed!).never

    User::Notification::MarkBatchAsRead.(user, [notification.uuid])
  end

  test "leaves notifications held for moderation pending" do
    user = create :user
    held, ordinary = create_held_and_ordinary_notifications(user)
    NotificationsChannel.expects(:broadcast_changed!).with(user)

    User::Notification::MarkBatchAsRead.(user, (held + [ordinary]).map(&:uuid))

    assert_equal([:pending] * 3, held.map { |n| n.reload.status })
    assert ordinary.reload.read?
  end

  test "marks an unread notification about held content as read, and leaves a pending one pending" do
    user = create :user
    unread = create :mentor_replied_to_discussion_notification, status: :unread, user:,
      params: { discussion_post: create(:mentor_discussion_post, moderation_status: :flagged) }
    pending = create :mentor_replied_to_discussion_notification, status: :pending, user:,
      params: { discussion_post: create(:mentor_discussion_post, moderation_status: :flagged) }

    User::Notification::MarkBatchAsRead.(user, [unread.uuid, pending.uuid])

    assert unread.reload.read?
    assert pending.reload.pending?
  end

  # Pending notifications about flagged, rejected and purgatory-authored content, plus one ordinary pending one.
  def create_held_and_ordinary_notifications(user)
    flagged = create(:mentor_discussion_post, moderation_status: :flagged)
    rejected = create(:mentor_discussion_post, moderation_status: :rejected)
    purgatory = create(:mentor_discussion_post, author: create(:user, moderation_status: :purgatory))
    held = [flagged, rejected, purgatory].map do |post|
      create :mentor_replied_to_discussion_notification, status: :pending, user:, params: { discussion_post: post }
    end
    ordinary = create :mentor_replied_to_discussion_notification, status: :pending, user:,
      params: { discussion_post: create(:mentor_discussion_post) }
    [held, ordinary]
  end
end

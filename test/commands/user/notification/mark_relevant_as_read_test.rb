require 'test_helper'

class User::Notifications::MarkRelevantAsReadTest < ActiveSupport::TestCase
  test "clears correct notifications" do
    user = create :user
    discussion = create(:mentor_discussion)
    discussion_post_1 = create(:mentor_discussion_post, discussion:)
    discussion_post_2 = create(:mentor_discussion_post, discussion:)
    relevant_1 = create :mentor_started_discussion_notification, status: :pending, user:,
      params: { discussion: }
    relevant_2 = create :mentor_replied_to_discussion_notification, status: :pending, user:,
      params: { discussion_post: discussion_post_1 }
    relevant_3 = create :mentor_replied_to_discussion_notification, status: :pending, user:,
      params: { discussion_post: discussion_post_2 }
    irrelevant_1 = create :mentor_started_discussion_notification, status: :pending, params: { discussion: }
    irrelevant_2 = create(:mentor_started_discussion_notification, status: :pending, user:)
    irrelevant_3 = create(:mentor_replied_to_discussion_notification, status: :pending, user:)
    irrelevant_4 = create :mentor_replied_to_discussion_notification, status: :pending,
      params: { discussion_post: discussion_post_2 }

    User::Notification::MarkRelevantAsRead.(user, relevant_1.path)

    assert_equal [relevant_1, relevant_2, relevant_3], User::Notification.read.order(:id)
    assert_equal [irrelevant_1, irrelevant_2, irrelevant_3, irrelevant_4], User::Notification.pending.order(:id)
  end

  test "broadcasts message" do
    user = create :user
    discussion = create(:mentor_discussion)
    notification = create :mentor_started_discussion_notification, status: :pending, user:,
      params: { discussion: }

    NotificationsChannel.expects(:broadcast_changed!).with(user)

    User::Notification::MarkRelevantAsRead.(user, notification.path)
  end

  test "does not broadcast if none were changed" do
    user = create :user
    discussion = create(:mentor_discussion)
    notification = create :mentor_started_discussion_notification, status: :read, user:,
      params: { discussion: }

    NotificationsChannel.expects(:broadcast_changed!).never

    User::Notification::MarkRelevantAsRead.(user, notification.path)
  end

  test "leaves notifications held for moderation pending" do
    user = create :user
    flagged = create(:mentor_discussion_post, moderation_status: :flagged)
    ordinary_post = create(:mentor_discussion_post)
    held = create :mentor_replied_to_discussion_notification, status: :pending, user:,
      params: { discussion_post: flagged }
    ordinary = create :mentor_replied_to_discussion_notification, status: :pending, user:,
      params: { discussion_post: ordinary_post }
    held.update_columns(path: ordinary.path)

    User::Notification::MarkRelevantAsRead.(user, ordinary.path)

    assert held.reload.pending?
    assert ordinary.reload.read?
  end

  test "marks an unread notification about held content as read, and leaves a pending one pending" do
    user = create :user
    unread = create :mentor_replied_to_discussion_notification, status: :unread, user:,
      params: { discussion_post: create(:mentor_discussion_post, moderation_status: :flagged) }
    pending = create :mentor_replied_to_discussion_notification, status: :pending, user:,
      params: { discussion_post: create(:mentor_discussion_post, moderation_status: :flagged) }
    pending.update_columns(path: unread.path)

    User::Notification::MarkRelevantAsRead.(user, unread.path)

    assert unread.reload.read?
    assert pending.reload.pending?
  end

  test "marks a pending notification about held content as read when the user can see the content" do
    user = create :user, roles: [:moderator]
    notification = create :mentor_replied_to_discussion_notification, status: :pending, user:,
      params: { discussion_post: create(:mentor_discussion_post, moderation_status: :flagged) }

    User::Notification::MarkRelevantAsRead.(user, notification.path)

    assert notification.reload.read?
  end
end

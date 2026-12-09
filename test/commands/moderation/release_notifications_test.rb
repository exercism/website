require "test_helper"

class Moderation::ReleaseNotificationsTest < ActiveSupport::TestCase
  def pending_notification_for(post)
    notification = create :mentor_replied_to_discussion_notification, params: { discussion_post: post }
    User::Notification::Activate.(notification)
    notification
  end

  test "sends the pending notifications for one piece of content that no longer holds them" do
    post = create :mentor_discussion_post, moderation_status: :unchecked_presume_unsafe
    other = create :mentor_discussion_post, moderation_status: :unchecked_presume_unsafe
    notification = pending_notification_for(post)
    other_notification = pending_notification_for(other)
    post.update_column(:moderation_status, :checked)

    Moderation::ReleaseNotifications.(Moderation::RetrieveNotificationsAboutContent.(post))

    assert notification.reload.unread?
    assert other_notification.reload.pending?
  end

  test "leaves notifications pending while the content still holds them" do
    post = create :mentor_discussion_post, moderation_status: :flagged
    notification = pending_notification_for(post)

    Moderation::ReleaseNotifications.(Moderation::RetrieveNotificationsAboutContent.(post))

    assert notification.reload.pending?
  end

  test "sends the pending notifications for everything a user wrote, however old" do
    author = create :user, moderation_status: :purgatory
    post = create :mentor_discussion_post, author:, created_at: 90.days.ago
    notification = pending_notification_for(post)
    author.update_column(:moderation_status, :approved)

    Moderation::ReleaseNotifications.(Moderation::RetrieveNotificationsAboutUser.(author))

    assert notification.reload.unread?
  end
end

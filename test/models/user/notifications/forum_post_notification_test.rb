require 'test_helper'

class User::Notifications::ForumPostNotificationTest < ActiveSupport::TestCase
  test "says who posted where, and links to the post" do
    user = create :user
    author = create :user, handle: "alice"
    thread = create :forum_thread, title: "Loops in Ruby"
    post = create(:forum_post, thread:, user: author, number: 3)

    notification = User::Notifications::ForumPostNotification.create!(user:, params: { post: })

    assert_equal "#{user.id}|forum_post|Forum::Post##{post.id}", notification.uniqueness_key
    assert_equal "<strong>alice</strong> posted in <strong>Loops in Ruby</strong>", notification.text
    assert_equal :avatar, notification.image_type
    assert_equal "https://test.exercism.org/forum/t/#{thread.slug}/#{thread.id}/3?notification_uuid=#{notification.uuid}",
      notification.url
    assert_equal "/forum/t/#{thread.slug}/#{thread.id}", notification.path
  end

  test "the email doesn't go if the post is deleted or hidden from the user" do
    notification = create :forum_post_notification, status: :unread
    assert notification.email_should_send?

    notification.post.update!(deleted_at: Time.current)
    refute notification.reload.email_should_send?

    moderators = create :forum_post_notification, status: :unread
    moderators.post.thread.update!(category: Forum::Category.find(:building_moderators))
    refute moderators.reload.email_should_send?
  end

  test "the email follows the user's forum email preference" do
    notification = create :forum_post_notification, status: :unread
    notification.user.communication_preferences.update!(email_on_forum_post_notification: false)

    User::Notification::SendEmail.(notification)

    assert notification.reload.email_skipped?

    sent = create :forum_post_notification, status: :unread
    User::Notification::SendEmail.(sent)
    assert sent.reload.email_sent?
  end
end

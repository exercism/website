require 'test_helper'

class User::Notifications::ForumPostNotificationTest < ActiveSupport::TestCase
  test "says who posted where, and links to the post" do
    user = create :user
    author = create :user, handle: "alice"
    thread = create :forum_thread, title: "Loops in Ruby?"
    post = create(:forum_post, thread:, user: author, number: 3)

    notification = User::Notifications::ForumPostNotification.create!(user:, params: { post: })

    assert_equal "#{user.id}|forum_post|Forum::Post##{post.id}", notification.uniqueness_key
    assert_equal "<strong>alice</strong> posted in “<strong>Loops in Ruby?</strong>”", notification.text
    assert_equal :avatar, notification.image_type
    assert_equal "https://test.exercism.org/forum/t/#{thread.slug}/#{thread.id}/3?notification_uuid=#{notification.uuid}",
      notification.url
    assert_equal "/forum/t/#{thread.slug}/#{thread.id}", notification.path
  end

  test "keeps angle brackets in a thread title as text" do
    user = create :user
    author = create :user, handle: "alice"
    thread = create :forum_thread, title: "Where is <exercise> & <b>more</b>?"
    post = create(:forum_post, thread:, user: author, number: 3)

    notification = User::Notifications::ForumPostNotification.create!(user:, params: { post: })

    assert_equal "<strong>alice</strong> posted in “<strong>Where is &lt;exercise&gt; &amp; &lt;b&gt;more&lt;/b&gt;?</strong>”",
      notification.text
  end

  test "a new thread says who started it, its title and its category" do
    user = create :user
    author = create :user, handle: "alice"
    thread = create :forum_thread, title: "Hello?", category: Forum::Category.find(:support_questions)
    post = create(:forum_post, thread:, user: author, number: 1)

    notification = User::Notifications::ForumThreadNotification.create!(user:,
      params: { thread:, watched_category_key: "support" })

    assert_equal "#{user.id}|forum_thread|Forum::Thread##{thread.id}", notification.uniqueness_key
    assert_equal "<strong>alice</strong> started a new thread titled “<strong>Hello?</strong>” in <strong>Questions</strong>",
      notification.text
    assert_equal post, notification.post
    assert_equal post, notification.moderated_content
    assert_equal Forum::Category.find(:support), notification.watched_category
    assert_equal "/forum/t/#{thread.slug}/#{thread.id}", notification.path
  end

  test "a mention says who mentioned the user and where" do
    author = create :user, handle: "alice"
    thread = create :forum_thread, title: "Loops in Ruby"
    post = create(:forum_post, thread:, user: author, number: 2)

    notification = User::Notifications::ForumMentionNotification.create!(user: create(:user), params: { post: })

    assert_equal "<strong>alice</strong> mentioned you in “<strong>Loops in Ruby</strong>”", notification.text
  end

  test "the email doesn't go if the post is deleted or hidden from the user" do
    %i[forum_post_notification forum_thread_notification forum_mention_notification].each do |factory|
      notification = create factory, status: :unread
      assert notification.email_should_send?

      notification.post.update!(deleted_at: Time.current)
      refute notification.reload.email_should_send?

      moderators = create factory, status: :unread
      moderators.post.thread.update!(category: Forum::Category.find(:building_moderators))
      refute moderators.reload.email_should_send?

      flagged = create factory, status: :unread
      flagged.post.update_column(:moderation_status, :flagged)
      refute flagged.reload.email_should_send?

      disabled = create factory, status: :unread
      disabled.post.update_column(:moderation_status, :author_disabled)
      refute disabled.reload.email_should_send?
    end
  end

  test "the email doesn't go if the forum has closed to the user" do
    notification = create :forum_post_notification, status: :unread
    close_forum!

    refute notification.reload.email_should_send?
  end

  test "each type of email follows its own preference" do
    {
      forum_post_notification: :email_on_forum_post_notification,
      forum_thread_notification: :email_on_forum_thread_notification,
      forum_mention_notification: :email_on_forum_mention_notification
    }.each do |factory, key|
      notification = create factory, status: :unread
      notification.user.communication_preferences.update!(key => false)
      User::Notification::SendEmail.(notification)
      assert notification.reload.email_skipped?, factory

      sent = create factory, status: :unread
      User::Notification::SendEmail.(sent)
      assert sent.reload.email_sent?, factory
    end
  end
end

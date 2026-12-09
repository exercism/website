require 'test_helper'

class User::Notifications::ActivateTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  test "updates status" do
    notification = create :notification

    User::Notification::Activate.(notification)

    assert_equal :unread, notification.status
  end

  test "broadcasts message" do
    user = create :user
    notification = create(:notification, user:)
    NotificationsChannel.expects(:broadcast_changed!).with(user)

    User::Notification::Activate.(notification)
  end

  test "defers the email by the delay instead of sending it at once" do
    freeze_time do
      notification = create(:mentor_started_discussion_notification)
      User::Notification::SendEmail.expects(:call).never

      args_matcher = ->(job_args) { job_args[0] == User::Notification::SendEmail.name }
      assert_enqueued_with job: MandateJob, at: Time.current + 10.minutes, args: args_matcher do
        User::Notification::Activate.(notification)
      end
    end
  end

  test "email delay is 10 minutes" do
    assert_equal 10.minutes, User::Notification::Activate::EMAIL_DELAY
  end

  test "does not email a notification that is read during the delay" do
    user = create :user
    notification = create(:mentor_started_discussion_notification, user:)

    User::Notification::Activate.(notification)
    notification.reload.update!(status: :read)

    assert_no_enqueued_jobs(only: ActionMailer::MailDeliveryJob) do
      perform_enqueued_jobs(only: MandateJob)
    end
    assert_equal "skipped", notification.reload.email_status
  end

  test "emails a notification that is still unread after the delay" do
    user = create :user
    notification = create(:mentor_started_discussion_notification, user:)

    User::Notification::Activate.(notification)

    assert_enqueued_jobs 1, only: ActionMailer::MailDeliveryJob do
      perform_enqueued_jobs(only: MandateJob)
    end
    assert_equal "sent", notification.reload.email_status
  end

  test "does not email if the user turns the email preference off during the delay" do
    user = create :user
    notification = create(:mentor_started_discussion_notification, user:)

    User::Notification::Activate.(notification)
    user.communication_preferences.update!(notification.email_communication_preferences_key => false)

    assert_no_enqueued_jobs(only: ActionMailer::MailDeliveryJob) do
      perform_enqueued_jobs(only: MandateJob)
    end
    assert_equal "skipped", notification.reload.email_status
  end

  test "does not update or publish if already unread" do
    notification = create :notification, status: :unread

    NotificationsChannel.expects(:broadcast_changed!).never
    User::Notification::Activate.(notification)
    assert_equal :unread, notification.status
  end

  test "does not update or publish if read" do
    notification = create :notification, status: :read

    NotificationsChannel.expects(:broadcast_changed!).never
    User::Notification::Activate.(notification)
    assert_equal :read, notification.status
  end

  test "skips a notification about a post that is unclassified, unchecked_presume_unsafe or flagged, or by a user in purgatory" do
    create :user, :system
    [
      create(:mentor_discussion_post, moderation_status: :unchecked_presume_unsafe),
      create(:mentor_discussion_post, moderation_status: :unclassified),
      create(:mentor_discussion_post, moderation_status: :flagged),
      create(:mentor_discussion_post, author: create(:user, moderation_status: :purgatory))
    ].each do |post|
      notification = create :mentor_replied_to_discussion_notification, params: { discussion_post: post }

      NotificationsChannel.expects(:broadcast_changed!).never
      User::Notification::Activate.(notification)

      assert notification.reload.pending?
    end
  end

  test "skips a notification about a post by a disabled user" do
    post = create :mentor_discussion_post, author: create(:user, moderation_status: :disabled)
    notification = create :mentor_replied_to_discussion_notification, params: { discussion_post: post }

    User::Notification::Activate.(notification)

    assert notification.reload.pending?
  end

  test "checks the content again once it holds the lock, so a flag committed after the notification was loaded holds it" do
    post = create :mentor_discussion_post, moderation_status: :checked
    notification = create :mentor_replied_to_discussion_notification, params: { discussion_post: post }
    notification.moderated_content.moderation_status

    Mentor::DiscussionPost.where(id: post.id).update_all(moderation_status: Mentor::DiscussionPost.moderation_statuses[:flagged])
    NotificationsChannel.expects(:broadcast_changed!).never
    User::Notification::Activate.(notification)

    assert notification.reload.pending?
  end

  test "locks the content and its author for share before the notification, in the order flagging uses" do
    post = create :mentor_discussion_post, moderation_status: :checked
    notification = create :mentor_replied_to_discussion_notification, params: { discussion_post: post }
    locks = []
    subscriber = ActiveSupport::Notifications.subscribe("sql.active_record") do |*, payload|
      sql = payload[:sql]
      locks << sql[/FROM "(\w+)"/, 1] if sql.include?("FOR SHARE") || sql.include?("FOR UPDATE")
    end

    User::Notification::Activate.(notification)

    assert_equal %w[mentor_discussion_posts users user_notifications], locks
  ensure
    ActiveSupport::Notifications.unsubscribe(subscriber)
  end

  test "activates a notification about a post that is skipped, checked, unchecked_presume_safe or approved" do
    %i[skipped checked unchecked_presume_safe approved].each do |status|
      post = create :mentor_discussion_post, moderation_status: status
      notification = create :mentor_replied_to_discussion_notification, params: { discussion_post: post }

      User::Notification::Activate.(notification)

      assert notification.reload.unread?
    end
  end

  test "records the moderated content when a notification is created" do
    post = create :mentor_discussion_post
    notification = create :mentor_replied_to_discussion_notification, params: { discussion_post: post }

    assert_equal ["Mentor::DiscussionPost", post.id], [notification.moderated_content_type, notification.moderated_content_id]
    assert_nil create(:notification).moderated_content_type
  end
end

require "test_helper"

class Moderation::HoldNotificationsTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  setup do
    create :user, :system
    @moderator = create :user, roles: [:moderator]
  end

  test "puts the unread notifications about a piece of content back to pending" do
    post = create :mentor_discussion_post
    other = create :mentor_discussion_post
    notification = active_notification_for(post)
    other_notification = active_notification_for(other)
    NotificationsChannel.expects(:broadcast_changed!).with(notification.user)

    Moderation::HoldNotifications.(Moderation::RetrieveNotificationsAboutContent.(post))

    assert notification.reload.pending?
    assert other_notification.reload.unread?
  end

  test "leaves notifications that were already read" do
    post = create :mentor_discussion_post
    notification = active_notification_for(post)
    notification.read!
    NotificationsChannel.expects(:broadcast_changed!).never

    Moderation::HoldNotifications.(Moderation::RetrieveNotificationsAboutContent.(post))

    assert notification.reload.read?
  end

  test "puts back the unread notifications about everything a user wrote" do
    author = create :user
    post = create(:mentor_discussion_post, author:, created_at: 90.days.ago)
    other_post = create :mentor_discussion_post
    notification = active_notification_for(post)
    other_notification = active_notification_for(other_post)

    Moderation::HoldNotifications.(Moderation::RetrieveNotificationsAboutUser.(author))

    assert notification.reload.pending?
    assert other_notification.reload.unread?
  end

  test "flagging content after its notification went out, then approving it, shows the notification again and emails it later" do
    post = create :mentor_discussion_post, author: create(:user, roles: []), moderation_status: :checked
    notification = active_notification_for(post)

    Moderation::FlagContent.(post, jev_flagged)

    assert notification.reload.pending?
    assert_no_email_sent_for(notification)

    Moderation::UpdateContentStatus.(post, :approved, actor: @moderator)
    assert_email_scheduled { perform_notification_activations }
    assert notification.reload.unread?
    assert_email_sent_for(notification)
  end

  test "rejecting reported content that was never flagged holds its notification, so nothing is emailed or listed" do
    post = create :mentor_discussion_post, author: create(:user, roles: [:staff]), moderation_status: :checked
    notification = active_notification_for(post)
    recipient = notification.user

    Moderation::ReportContent.(post, create(:user, roles: [:staff]), "Rude")
    assert post.reload.moderation_checked?
    assert notification.reload.unread?
    assert_equal [notification.uuid], dropdown_ids(recipient)

    NotificationsChannel.expects(:broadcast_changed!).with(recipient)
    Moderation::UpdateContentStatus.(post, :rejected, actor: @moderator)

    assert notification.reload.pending?
    assert_empty dropdown_ids(recipient)
    assert_equal 0, recipient.notifications.unread.count
    assert_empty User::Notification::Retrieve.(recipient).to_a
    assert_no_email_sent_for(notification)
  end

  test "flagging content after its notification went out, then rejecting it, sends nothing" do
    post = create :mentor_discussion_post, author: create(:user, roles: []), moderation_status: :checked
    notification = active_notification_for(post)

    Moderation::FlagContent.(post, jev_flagged)
    Moderation::UpdateContentStatus.(post, :rejected, actor: @moderator)

    assert notification.reload.pending?
    assert_no_email_sent_for(notification)
  end

  test "flagging content leaves a notification that was already read" do
    post = create :mentor_discussion_post, author: create(:user, roles: []), moderation_status: :checked
    notification = active_notification_for(post)
    notification.read!

    Moderation::FlagContent.(post, jev_flagged)

    assert notification.reload.read?
  end

  test "tells the recipient once the transaction commits" do
    post = create :mentor_discussion_post
    notification = active_notification_for(post)
    stream = NotificationsChannel.broadcasting_for(notification.user)
    clear_messages(stream)

    ActiveRecord::Base.transaction do
      Moderation::HoldNotifications.(Moderation::RetrieveNotificationsAboutContent.(post))

      assert_no_broadcasts stream
    end

    assert_broadcasts stream, 1
  end

  test "tells nobody if the transaction rolls back" do
    post = create :mentor_discussion_post
    notification = active_notification_for(post)
    stream = NotificationsChannel.broadcasting_for(notification.user)
    clear_messages(stream)

    ActiveRecord::Base.transaction do
      Moderation::HoldNotifications.(Moderation::RetrieveNotificationsAboutContent.(post))
      raise ActiveRecord::Rollback
    end

    assert_no_broadcasts stream
    assert notification.reload.unread?
  end

  test "putting the author in purgatory holds their notifications, and releasing them sends them" do
    author = create :user, roles: []
    post = create(:mentor_discussion_post, author:, moderation_status: :checked)
    notification = active_notification_for(post)

    Moderation::FlagUser.(author, jev_flagged)

    assert author.reload.in_purgatory?
    assert notification.reload.pending?
    assert_no_email_sent_for(notification)

    Moderation::UpdateUserStatus.(author, :approved, @moderator)
    assert_email_scheduled { perform_notification_activations }
    assert notification.reload.unread?
    assert_email_sent_for(notification)
  end

  test "disabling the author holds their notifications, and enabling them sends them" do
    author = create :user, roles: []
    post = create(:mentor_discussion_post, author:, moderation_status: :checked)
    notification = active_notification_for(post)

    Moderation::UpdateUserStatus.(author, :disabled, @moderator)

    assert notification.reload.pending?
    assert_no_email_sent_for(notification)

    Moderation::UpdateUserStatus.(author, :none, @moderator)
    assert_email_scheduled { perform_notification_activations }
    assert notification.reload.unread?
    assert_email_sent_for(notification)
  end

  private
  def dropdown_ids(user) = AssembleNotificationsList.(user, { for_header: true })[:results].map { |r| r[:uuid] }

  def active_notification_for(post)
    create(:mentor_replied_to_discussion_notification, params: { discussion_post: post }).tap do |notification|
      User::Notification::Activate.(notification)
      assert notification.reload.unread?
    end
  end

  # The scheduled email runs later, so the tests run it by hand.
  def assert_no_email_sent_for(notification)
    assert_no_enqueued_jobs(only: ActionMailer::MailDeliveryJob) { User::Notification::SendEmail.(notification) }
    assert notification.reload.email_pending?
  end

  def assert_email_sent_for(notification)
    assert_enqueued_jobs(1, only: ActionMailer::MailDeliveryJob) { User::Notification::SendEmail.(notification) }
    assert notification.reload.email_sent?
  end

  def assert_email_scheduled(&)
    args_matcher = ->(job_args) { job_args[0] == User::Notification::SendEmail.name }
    assert_enqueued_with(job: MandateJob, args: args_matcher, &)
  end
end

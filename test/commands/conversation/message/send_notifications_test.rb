require "test_helper"

class Conversation::Message::SendNotificationsTest < ActiveSupport::TestCase
  include ActionMailer::TestHelper

  test "emails everyone else in the conversation" do
    alice = create :user, handle: "alice"
    bob = create :user
    carol = create :user
    conversation = create :conversation, users: [alice, bob, carol]
    message = create :conversation_message, conversation:, user: alice

    Conversation::Message::SendNotifications.(message)

    notifications = User::Notifications::ConversationMessageNotification.all
    assert_equal [bob, carol].map(&:id).sort, notifications.map(&:user_id).sort
    assert(notifications.all?(&:email_only?))
    assert_equal "alice", notifications.first.sender_handle
    assert_equal message, notifications.first.message
  end

  test "leaves out people who muted the conversation" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    Conversation::Mute.(conversation, bob)
    message = create :conversation_message, conversation:, user: alice

    Conversation::Message::SendNotifications.(message)

    assert_equal 0, User::Notifications::ConversationMessageNotification.count
  end

  test "sends the email ten minutes later" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    message = create :conversation_message, conversation:, user: alice

    freeze_time do
      assert_enqueued_with(job: MandateJob, at: 10.minutes.from_now) do
        Conversation::Message::SendNotifications.(message)
      end
    end

    assert_enqueued_emails 1 do
      perform_enqueued_jobs(only: MandateJob)
    end
  end

  test "sends no email to someone who has read the message by then" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    message = create :conversation_message, conversation:, user: alice

    Conversation::Message::SendNotifications.(message)
    Conversation::UpdateReading.(conversation, bob, message.id)

    assert_no_enqueued_emails do
      perform_enqueued_jobs(only: MandateJob)
    end
  end

  test "sends no email about a message deleted by then" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    message = create :conversation_message, conversation:, user: alice

    Conversation::Message::SendNotifications.(message)
    Conversation::Message::Delete.(message)

    assert_no_enqueued_emails do
      perform_enqueued_jobs(only: MandateJob)
    end
  end

  test "sends no email to someone who muted the conversation by then" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    message = create :conversation_message, conversation:, user: alice

    Conversation::Message::SendNotifications.(message)
    Conversation::Mute.(conversation, bob)

    assert_no_enqueued_emails do
      perform_enqueued_jobs(only: MandateJob)
    end
  end

  test "people who turned the emails off get none" do
    alice = create :user
    bob = create :user
    bob.communication_preferences.update!(email_on_conversation_message_notification: false)
    conversation = create :conversation, users: [alice, bob]
    message = create :conversation_message, conversation:, user: alice

    Conversation::Message::SendNotifications.(message)

    assert_no_enqueued_emails do
      perform_enqueued_jobs(only: MandateJob)
    end
  end
end

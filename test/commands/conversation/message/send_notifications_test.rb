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

  test "sends the email" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    message = create :conversation_message, conversation:, user: alice

    assert_enqueued_emails 1 do
      Conversation::Message::SendNotifications.(message)
    end
  end

  test "people who turned the emails off get none" do
    alice = create :user
    bob = create :user
    bob.communication_preferences.update!(email_on_conversation_message_notification: false)
    conversation = create :conversation, users: [alice, bob]
    message = create :conversation_message, conversation:, user: alice

    assert_no_enqueued_emails do
      Conversation::Message::SendNotifications.(message)
    end
  end
end

require 'test_helper'

class User::Notifications::ConversationMessageNotificationTest < ActiveSupport::TestCase
  test "keys are valid" do
    alice = create :user, handle: "alice"
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    message = create(:conversation_message, conversation:, user: alice)

    notification = User::Notifications::ConversationMessageNotification.create!(
      user: bob,
      params: { message_id: message.id, conversation_id: conversation.id, sender_handle: "alice" }
    )

    assert_equal "#{bob.id}|conversation_message|Conversation::Message##{message.id}", notification.uniqueness_key
    assert_equal "<strong>alice</strong> sent you a message", notification.text
    assert_equal :avatar, notification.image_type
    assert_equal alice.avatar_url, notification.image_url
    assert_equal "https://test.exercism.org/messages/#{conversation.id}", notification.url
    assert_equal "/messages/#{conversation.id}", notification.path
    assert_equal message, notification.message
    assert_equal "email_on_conversation_message_notification", notification.email_communication_preferences_key
  end

  test "has no message once the message is deleted" do
    message = create :conversation_message
    notification = User::Notifications::ConversationMessageNotification.create!(
      user: create(:user),
      params: { message_id: message.id, conversation_id: message.conversation_id, sender_handle: message.user.handle }
    )

    message.destroy!

    assert_nil notification.reload.message
  end
end

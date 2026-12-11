require "test_helper"

class Conversation::Message::DeleteTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  test "deletes the message and moves the conversation back to the message before" do
    alice = create :user
    conversation = create :conversation, users: [alice, create(:user)]
    first = Conversation::Message::Create.(conversation, alice, "One")
    travel 1.minute
    second = Conversation::Message::Create.(conversation, alice, "Two")

    Conversation::Message::Delete.(second)

    assert_equal [first], conversation.messages.reload.to_a
    assert_equal first.created_at, conversation.reload.last_message_at
  end

  test "the conversation stays when its last message goes" do
    message = create :conversation_message
    conversation = message.conversation

    Conversation::Message::Delete.(message)

    assert Conversation.exists?(conversation.id)
    assert_nil conversation.reload.last_message_at
  end

  test "tells the people in the conversation" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    message = create(:conversation_message, conversation:, user: alice)

    assert_broadcasts(ConversationsChannel.broadcasting_for(bob), 1) { Conversation::Message::Delete.(message) }
  end
end

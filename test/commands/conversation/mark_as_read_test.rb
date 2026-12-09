require "test_helper"

class Conversation::MarkAsReadTest < ActiveSupport::TestCase
  test "marks every message as read" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    create :conversation_message, conversation:, user: alice
    latest = create :conversation_message, conversation:, user: alice

    Conversation::MarkAsRead.(conversation, bob)

    assert_equal latest.id, conversation.participants.find_by(user: bob).last_read_message_id
  end

  test "the mark only moves forwards" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    message = create :conversation_message, conversation:, user: alice
    participant = conversation.participants.find_by(user: bob)
    participant.update!(last_read_message_id: message.id + 100)

    Conversation::MarkAsRead.(conversation, bob)

    assert_equal message.id + 100, participant.reload.last_read_message_id
  end
end

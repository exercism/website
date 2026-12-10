require "test_helper"

class Conversation::UpdateReadingTest < ActiveSupport::TestCase
  test "marks the messages up to the one seen as read" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    seen = create :conversation_message, conversation:, user: alice
    create :conversation_message, conversation:, user: alice

    Conversation::UpdateReading.(conversation, bob, seen.id)

    assert_equal seen.id, conversation.participants.find_by(user: bob).last_read_message_id
  end

  test "the mark only moves forwards" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    first = create :conversation_message, conversation:, user: alice
    second = create :conversation_message, conversation:, user: alice
    participant = conversation.participants.find_by(user: bob)
    participant.update!(last_read_message_id: second.id)

    Conversation::UpdateReading.(conversation, bob, first.id)

    assert_equal second.id, participant.reload.last_read_message_id
  end

  test "the mark stops at the conversation's latest message" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    latest = create :conversation_message, conversation:, user: alice

    Conversation::UpdateReading.(conversation, bob, latest.id + 100)

    assert_equal latest.id, conversation.participants.find_by(user: bob).last_read_message_id
  end

  test "changes only this person's reading" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    message = create :conversation_message, conversation:, user: alice

    Conversation::UpdateReading.(conversation, bob, message.id)

    assert_equal 0, conversation.participants.find_by(user: alice).last_read_message_id
  end
end

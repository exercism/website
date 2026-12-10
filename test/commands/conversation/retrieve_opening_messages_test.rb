require "test_helper"

class Conversation::RetrieveOpeningMessagesTest < ActiveSupport::TestCase
  test "gives the latest page when little is new" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    messages = Array.new(60) { create :conversation_message, conversation:, user: bob }

    actual = Conversation::RetrieveOpeningMessages.(conversation, alice, messages[-3].id)

    assert_equal messages.last(50), actual
  end

  test "reaches back to a few messages before the first new one" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    messages = Array.new(70) { create :conversation_message, conversation:, user: bob }
    # Alice's own messages are never new to her.
    create :conversation_message, conversation:, user: alice

    actual = Conversation::RetrieveOpeningMessages.(conversation, alice, messages[9].id)

    assert_equal messages[5..].first, actual.first
    assert_equal 66, actual.size
  end

  test "stops at the most it gives" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    messages = create_list :conversation_message, 210, conversation:, user: bob

    actual = Conversation::RetrieveOpeningMessages.(conversation, alice, 0)

    assert_equal messages.last(200), actual
  end
end

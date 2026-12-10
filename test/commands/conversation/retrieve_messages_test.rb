require "test_helper"

class Conversation::RetrieveMessagesTest < ActiveSupport::TestCase
  test "gives the latest messages, oldest first" do
    conversation = create :conversation
    messages = Array.new(4) { create :conversation_message, conversation: }
    create :conversation_message

    assert_equal messages.last(3), Conversation::RetrieveMessages.(conversation, limit: 3)
  end

  test "gives the messages before an id" do
    conversation = create :conversation
    messages = Array.new(5) { create :conversation_message, conversation: }

    assert_equal messages[1..2], Conversation::RetrieveMessages.(conversation, before: messages[3].id, limit: 2)
    assert_equal messages[0..0], Conversation::RetrieveMessages.(conversation, before: messages[1].id, limit: 2)
  end

  test "gives the messages after an id" do
    conversation = create :conversation
    messages = Array.new(5) { create :conversation_message, conversation: }

    assert_equal messages[2..3], Conversation::RetrieveMessages.(conversation, after: messages[1].id, limit: 2)
    assert_empty Conversation::RetrieveMessages.(conversation, after: messages.last.id)
  end
end

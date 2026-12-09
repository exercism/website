require "test_helper"

class Conversation::CountUnreadMessagesTest < ActiveSupport::TestCase
  test "counts other people's messages the user hasn't read" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    create :conversation_message, conversation:, user: alice
    create :conversation_message, conversation:, user: alice
    create :conversation_message, conversation:, user: bob

    assert_equal 2, Conversation::CountUnreadMessages.(bob)
    assert_equal 1, Conversation::CountUnreadMessages.(alice)

    Conversation::MarkAsRead.(conversation, bob)

    assert_equal 0, Conversation::CountUnreadMessages.(bob)
  end

  test "leaves out muted conversations" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    create :conversation_message, conversation:, user: alice
    Conversation::Mute.(conversation, bob)

    assert_equal 0, Conversation::CountUnreadMessages.(bob)
  end

  test "adds up every conversation" do
    alice = create :user
    bob = create :user
    carol = create :user
    create :conversation_message, conversation: create(:conversation, users: [alice, bob]), user: alice
    create :conversation_message, conversation: create(:conversation, users: [carol, bob]), user: carol

    assert_equal 2, Conversation::CountUnreadMessages.(bob)
  end
end

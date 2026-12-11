require "test_helper"

class Conversation::CountUnreadConversationsTest < ActiveSupport::TestCase
  test "counts conversations with other people's messages the user hasn't read" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    create :conversation_message, conversation:, user: alice
    latest = create :conversation_message, conversation:, user: alice
    create :conversation_message, conversation:, user: bob

    assert_equal 1, Conversation::CountUnreadConversations.(bob)
    assert_equal 1, Conversation::CountUnreadConversations.(alice)

    Conversation::UpdateReading.(conversation, bob, latest.id)

    assert_equal 0, Conversation::CountUnreadConversations.(bob)
  end

  test "leaves out muted conversations" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    create :conversation_message, conversation:, user: alice
    Conversation::Mute.(conversation, bob)

    assert_equal 0, Conversation::CountUnreadConversations.(bob)
  end

  test "counts each conversation once, however many unread messages it has" do
    alice = create :user
    bob = create :user
    carol = create :user
    with_alice = create :conversation, users: [alice, bob]
    3.times { create :conversation_message, conversation: with_alice, user: alice }
    create :conversation_message, conversation: create(:conversation, users: [carol, bob]), user: carol

    assert_equal 2, Conversation::CountUnreadConversations.(bob)
  end
end

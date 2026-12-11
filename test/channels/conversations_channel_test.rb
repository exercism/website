require "test_helper"

class ConversationsChannelTest < ActionCable::Channel::TestCase
  test "a signed-in user subscribes to their own stream" do
    user = create :user
    stub_connection current_user: user

    subscribe

    assert subscription.confirmed?
    assert_has_stream_for user
  end

  test "while messages are closed, everyone but admins is rejected" do
    close_messages!

    stub_connection current_user: create(:user)
    subscribe
    assert subscription.rejected?

    admin = create :user, :admin
    stub_connection current_user: admin
    subscribe
    assert subscription.confirmed?
    assert_has_stream_for admin
  end

  test "a signed-out visitor is rejected" do
    stub_connection current_user: nil

    subscribe

    assert subscription.rejected?
  end

  test ".broadcast_changed! tells only the people in the conversation" do
    alice = create :user
    bob = create :user
    outsider = create :user
    conversation = create :conversation, users: [alice, bob]
    message = { type: "conversations.changed", conversation_id: conversation.id }

    assert_broadcast_on(ConversationsChannel.broadcasting_for(alice), message) do
      assert_broadcast_on(ConversationsChannel.broadcasting_for(bob), message) do
        assert_no_broadcasts(ConversationsChannel.broadcasting_for(outsider)) do
          ConversationsChannel.broadcast_changed!(conversation)
        end
      end
    end
  end

  test ".broadcast_changed! sends a new or edited message as each person sees it" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    message = create :conversation_message, conversation:, user: alice

    %i[message_created message_updated].each do |change|
      for_alice = {
        type: "conversations.changed", conversation_id: conversation.id, change:,
        message: SerializeConversationMessage.(message, alice)
      }
      for_bob = for_alice.merge(message: SerializeConversationMessage.(message, bob))

      assert_broadcast_on(ConversationsChannel.broadcasting_for(alice), for_alice) do
        assert_broadcast_on(ConversationsChannel.broadcasting_for(bob), for_bob) do
          ConversationsChannel.broadcast_changed!(conversation, change:, message:)
        end
      end
    end
  end

  test ".broadcast_changed! sends the id of a deleted message" do
    alice = create :user
    conversation = create :conversation, users: [alice, create(:user)]
    message = create :conversation_message, conversation:, user: alice
    message.destroy!
    expected = {
      type: "conversations.changed", conversation_id: conversation.id,
      change: :message_deleted, message_id: message.id
    }

    assert_broadcast_on(ConversationsChannel.broadcasting_for(alice), expected) do
      ConversationsChannel.broadcast_changed!(conversation, change: :message_deleted, message:)
    end
  end
end

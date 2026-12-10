require "test_helper"

class ConversationsChannelTest < ActionCable::Channel::TestCase
  test "a signed-in user subscribes to their own stream" do
    user = create :user
    stub_connection current_user: user

    subscribe

    assert subscription.confirmed?
    assert_has_stream_for user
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

  test ".broadcast_changed! waits until the transaction commits" do
    alice = create :user
    conversation = create :conversation, users: [alice, create(:user)]

    ActiveRecord::Base.transaction do
      ConversationsChannel.broadcast_changed!(conversation)

      assert_no_broadcasts ConversationsChannel.broadcasting_for(alice)
    end

    assert_broadcasts ConversationsChannel.broadcasting_for(alice), 1
  end

  test ".broadcast_changed! sends nothing if the transaction rolls back" do
    alice = create :user
    conversation = create :conversation, users: [alice, create(:user)]

    ActiveRecord::Base.transaction do
      ConversationsChannel.broadcast_changed!(conversation)

      raise ActiveRecord::Rollback
    end

    assert_no_broadcasts ConversationsChannel.broadcasting_for(alice)
  end
end

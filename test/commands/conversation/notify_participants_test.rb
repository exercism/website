require "test_helper"

class Conversation::NotifyParticipantsTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  test "tells everyone in the conversation" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]

    Conversation::NotifyParticipants.(conversation)

    assert_broadcasts ConversationsChannel.broadcasting_for(alice), 1
    assert_broadcasts ConversationsChannel.broadcasting_for(bob), 1
  end

  test "waits until the transaction commits" do
    alice = create :user
    conversation = create :conversation, users: [alice, create(:user)]

    ActiveRecord::Base.transaction do
      Conversation::NotifyParticipants.(conversation)

      assert_no_broadcasts ConversationsChannel.broadcasting_for(alice)
    end

    assert_broadcasts ConversationsChannel.broadcasting_for(alice), 1
  end

  test "sends nothing if the transaction rolls back" do
    alice = create :user
    conversation = create :conversation, users: [alice, create(:user)]

    ActiveRecord::Base.transaction do
      Conversation::NotifyParticipants.(conversation)

      raise ActiveRecord::Rollback
    end

    assert_no_broadcasts ConversationsChannel.broadcasting_for(alice)
  end
end

require "test_helper"

class Conversation::DeleteForUserTest < ActiveSupport::TestCase
  test "deletes the user's conversations for everyone in them" do
    alice = create :user
    bob = create :user
    theirs = create :conversation, users: [alice, bob]
    create :conversation_message, conversation: theirs, user: bob
    others = create :conversation, users: [bob, create(:user)]
    create :conversation_message, conversation: others, user: bob

    Conversation::DeleteForUser.(alice)

    refute Conversation.exists?(theirs.id)
    assert Conversation.exists?(others.id)
    assert_equal 1, others.messages.count
  end

  test "deletes the user's messages in conversations they have left" do
    alice = create :user
    conversation = create :conversation, users: [create(:user), create(:user)]
    create :conversation_message, conversation:, user: alice

    Conversation::DeleteForUser.(alice)

    assert_equal 0, Conversation::Message.where(user: alice).count
  end
end

require "test_helper"

class Conversation::RemoveUserTest < ActiveSupport::TestCase
  test "removes the user and their messages, and keeps the conversation for everyone else" do
    alice = create :user
    bob = create :user
    carol = create :user
    conversation = create :conversation, users: [alice, bob, carol]
    create :conversation_message, conversation:, user: alice, created_at: 1.minute.ago
    bobs = create :conversation_message, conversation:, user: bob, created_at: 2.minutes.ago

    Conversation::RemoveUser.(alice)

    conversation.reload
    assert_equal [bobs], conversation.messages.to_a
    assert_equal_arrays [bob, carol], conversation.users.to_a
    assert_equal Conversation::DetermineParticipantsKey.([bob, carol]), conversation.participants_key
    assert_in_delta bobs.created_at, conversation.last_message_at, 1.second
  end

  test "leaves the user's other conversations alone" do
    alice = create :user
    bob = create :user
    others = create :conversation, users: [bob, create(:user)]
    create :conversation_message, conversation: others, user: bob
    theirs = create :conversation, users: [alice, bob]
    create :conversation_message, conversation: theirs, user: bob

    Conversation::RemoveUser.(alice)

    assert_equal 1, others.messages.count
    assert_equal 2, others.participants.count
  end

  test "deletes a conversation with no messages left" do
    alice = create :user
    conversation = create :conversation, users: [alice, create(:user)]
    create :conversation_message, conversation:, user: alice

    Conversation::RemoveUser.(alice)

    refute Conversation.exists?(conversation.id)
  end

  test "keeps a key that no other conversation has" do
    alice = create :user
    bob = create :user, :admin
    carol = create :user
    pair = create :conversation, users: [bob, carol]
    group = create :conversation, users: [alice, bob, carol]
    create :conversation_message, conversation: group, user: bob

    Conversation::RemoveUser.(alice)

    refute_equal pair.participants_key, group.reload.participants_key
    assert_equal pair, Conversation::Start.(bob, [carol], "Hi")
  end

  test "lets the user start a conversation with the same people again" do
    alice = create :user, :admin
    bob = create :user
    conversation = create :conversation, users: [alice, bob, create(:user)]
    create :conversation_message, conversation:, user: bob

    Conversation::RemoveUser.(alice)
    started = Conversation::Start.(alice, conversation.users.to_a, "Hello again")

    refute_equal conversation, started
  end

  test "deletes the user's messages in conversations they have left" do
    alice = create :user
    conversation = create :conversation, users: [create(:user), create(:user)]
    create :conversation_message, conversation:, user: alice
    create(:conversation_message, conversation:)

    Conversation::RemoveUser.(alice)

    assert_equal 0, Conversation::Message.where(user: alice).count
    assert_equal 1, conversation.messages.count
  end

  test "tells everyone left that the conversation changed" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob, create(:user)]
    create :conversation_message, conversation:, user: bob

    Conversation::NotifyParticipants.expects(:call).with(conversation)

    Conversation::RemoveUser.(alice)
  end
end

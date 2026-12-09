require "test_helper"

class Conversation::MuteTest < ActiveSupport::TestCase
  test "mutes and unmutes the conversation for one person" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]

    Conversation::Mute.(conversation, alice)

    assert conversation.participants.find_by(user: alice).muted
    refute conversation.participants.find_by(user: bob).muted

    Conversation::Unmute.(conversation, alice)

    refute conversation.participants.find_by(user: alice).muted
  end
end

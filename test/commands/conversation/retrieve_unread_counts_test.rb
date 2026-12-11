require "test_helper"

class Conversation::RetrieveUnreadCountsTest < ActiveSupport::TestCase
  test "counts each conversation's unread messages, leaving out muted ones" do
    alice = create :user
    bob = create :user
    carol = create :user
    one = create :conversation, users: [alice, bob]
    muted = create :conversation, users: [carol, bob]
    read = create :conversation, users: [alice, bob, carol]
    2.times { create :conversation_message, conversation: one, user: alice }
    create :conversation_message, conversation: muted, user: carol
    seen = create :conversation_message, conversation: read, user: alice
    Conversation::Mute.(muted, bob)
    Conversation::UpdateReading.(read, bob, seen.id)

    counts = Conversation::RetrieveUnreadCounts.(bob, [one.id, muted.id, read.id])

    assert_equal({ one.id => 2 }, counts)
  end
end

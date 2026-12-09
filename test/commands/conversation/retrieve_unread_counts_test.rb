require "test_helper"

class Conversation::RetrieveUnreadCountsTest < ActiveSupport::TestCase
  test "counts each conversation's unread messages, muted ones included" do
    alice = create :user
    bob = create :user
    carol = create :user
    one = create :conversation, users: [alice, bob]
    two = create :conversation, users: [carol, bob]
    read = create :conversation, users: [alice, bob, carol]
    2.times { create :conversation_message, conversation: one, user: alice }
    create :conversation_message, conversation: two, user: carol
    create :conversation_message, conversation: read, user: alice
    Conversation::Mute.(two, bob)
    Conversation::MarkAsRead.(read, bob)

    counts = Conversation::RetrieveUnreadCounts.(bob, [one.id, two.id, read.id])

    assert_equal({ one.id => 2, two.id => 1 }, counts)
  end
end

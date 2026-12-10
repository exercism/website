require "test_helper"

class SerializeConversationsTest < ActiveSupport::TestCase
  test "serializes each conversation for the viewer" do
    alice = create :user, handle: "alice"
    bob = create :user, handle: "bob"
    carol = create :user, handle: "carol"
    conversation = create :conversation, users: [alice, carol, bob]
    create :conversation_message, conversation:, user: alice, content_markdown: "First"
    latest = create :conversation_message, conversation:, user: bob, content_markdown: "A *long* #{'word ' * 40}"
    conversation.update!(last_message_at: latest.created_at)

    actual = SerializeConversations.(Conversation::RetrieveForUser.(alice), alice)

    expected = [{
      id: conversation.id,
      people: [SerializeConversationUser.(bob), SerializeConversationUser.(carol)],
      latest_message: { author_handle: "bob", excerpt: "A long #{'word ' * 21}word..." },
      last_message_at: latest.created_at.iso8601,
      message_count: 2,
      unread_count: 1,
      is_muted: false,
      links: { self: Exercism::Routes.conversation_path(conversation) }
    }]
    assert_equal expected, actual
  end

  test "a conversation without messages has no latest message" do
    alice = create :user
    create :conversation, users: [alice, create(:user)]

    actual = SerializeConversations.(Conversation::RetrieveForUser.(alice), alice)

    assert_nil actual.first[:latest_message]
    assert_equal 0, actual.first[:message_count]
    assert_equal 0, actual.first[:unread_count]
  end

  test "a muted conversation has no unread messages" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    create :conversation_message, conversation:, user: bob
    Conversation::Mute.(conversation, alice)

    actual = SerializeConversations.(Conversation::RetrieveForUser.(alice), alice)

    assert_equal 0, actual.first[:unread_count]
    assert actual.first[:is_muted]
  end
end

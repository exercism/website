require "test_helper"

class SerializeConversationMessageTest < ActiveSupport::TestCase
  test "the viewer's own message has its markdown and its link" do
    message = create :conversation_message, content_markdown: "Hi *there*"

    expected = {
      id: message.id,
      author: SerializeConversationUser.(message.user),
      content_markdown: "Hi *there*",
      content_html: "<p>Hi <em>there</em></p>\n",
      created_at: message.created_at.iso8601,
      edited_at: nil,
      is_own: true,
      links: { self: Exercism::Routes.api_conversation_message_path(message.conversation_id, message) }
    }
    assert_equal expected, SerializeConversationMessage.(message, message.user)
  end

  test "someone else's message has neither" do
    message = create :conversation_message

    actual = SerializeConversationMessage.(message, create(:user))

    assert_nil actual[:content_markdown]
    assert_nil actual[:links]
    refute actual[:is_own]
  end
end

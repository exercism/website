require "test_helper"

class Conversation::MessageTest < ActiveSupport::TestCase
  test "renders its markdown to HTML" do
    message = create :conversation_message, content_markdown: "Hello **there**"

    assert_equal "<p>Hello <strong>there</strong></p>\n", message.content_html
  end

  test "links get rel=nofollow" do
    message = create :conversation_message, content_markdown: "[a site](https://example.com)"

    assert_includes message.content_html, 'nofollow'
  end

  test "needs some content" do
    message = build :conversation_message, content_markdown: ""

    refute message.valid?
  end

  test "has a maximum length" do
    message = build :conversation_message, content_markdown: "a" * (Conversation::Message::MAX_LENGTH + 1)

    refute message.valid?
  end
end

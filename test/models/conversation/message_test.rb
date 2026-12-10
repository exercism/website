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

  test "renders with the strict rules, math and other sites' images as links" do
    message = create :conversation_message,
      content_markdown: %(<a href="/x" class="btn">x</a> [math]x^2[/math] ![cat](https://elsewhere.example.com/x.png))

    refute_includes message.content_html, "class="
    assert_includes message.content_html, %(<code data-math="inline">x^2</code>)
    assert_includes message.content_html, %(<a href="https://elsewhere.example.com/x.png" rel="nofollow">cat</a>)
  end

  test "render_content_html! re-renders from the markdown without touching updated_at" do
    message = create :conversation_message, content_markdown: "Hello"
    message.update_column(:content_html, "<p>old</p>")
    updated_at = message.reload.updated_at

    message.render_content_html!

    assert_equal "<p>Hello</p>\n", message.reload.content_html
    assert_equal updated_at, message.updated_at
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

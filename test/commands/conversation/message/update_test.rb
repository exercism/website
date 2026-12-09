require "test_helper"

class Conversation::Message::UpdateTest < ActiveSupport::TestCase
  test "changes the content and marks the message as edited" do
    message = create :conversation_message, content_markdown: "Helo"

    freeze_time do
      Conversation::Message::Update.(message, "Hello *there*")

      assert_equal "Hello *there*", message.reload.content_markdown
      assert_equal "<p>Hello <em>there</em></p>\n", message.content_html
      assert_equal Time.current, message.edited_at
    end
  end

  test "an unchanged message isn't marked as edited" do
    message = create :conversation_message, content_markdown: "Hello"

    Conversation::Message::Update.(message, "Hello")

    refute message.reload.edited?
  end

  test "refuses empty content" do
    message = create :conversation_message

    assert_raises(ActiveRecord::RecordInvalid) { Conversation::Message::Update.(message, "") }
  end
end

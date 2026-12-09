require "test_helper"

class Conversation::Message::CreateTest < ActiveSupport::TestCase
  test "adds the message and moves the conversation's time" do
    alice = create :user
    conversation = create :conversation, users: [alice, create(:user)]

    message = Conversation::Message::Create.(conversation, alice, "Hello")

    assert_equal alice, message.user
    assert_equal "Hello", message.content_markdown
    assert_equal message.created_at, conversation.reload.last_message_at
  end

  test "the author has read their own message" do
    alice = create :user
    conversation = create :conversation, users: [alice, create(:user)]

    message = Conversation::Message::Create.(conversation, alice, "Hello")

    assert_equal message.id, conversation.participants.find_by(user: alice).last_read_message_id
  end

  test "only people in the conversation can write in it" do
    conversation = create :conversation

    assert_raises(ConversationNotAllowedError) { Conversation::Message::Create.(conversation, create(:user), "Hi") }
  end

  test "queues the emails" do
    alice = create :user
    conversation = create :conversation, users: [alice, create(:user)]

    assert_enqueued_jobs 1, only: MandateJob do
      Conversation::Message::Create.(conversation, alice, "Hello")
    end
  end
end

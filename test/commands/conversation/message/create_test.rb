require "test_helper"

class Conversation::Message::CreateTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  test "adds the message and moves the conversation's time" do
    alice = create :user
    conversation = create :conversation, users: [alice, create(:user)]

    message = Conversation::Message::Create.(conversation, alice, "Hello")

    assert_equal alice, message.user
    assert_equal "Hello", message.content_markdown
    assert_equal message.created_at, conversation.reload.last_message_at
  end

  test "the author's reading doesn't move, and their message isn't unread for them" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]
    create :conversation_message, conversation:, user: bob

    Conversation::Message::Create.(conversation, alice, "Hello")

    assert_equal 0, conversation.participants.find_by(user: alice).last_read_message_id
    assert_equal({ conversation.id => 1 }, Conversation::RetrieveUnreadCounts.(alice, [conversation.id]))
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

  test "fetches the titles of the message's links later" do
    alice = create :user
    conversation = create :conversation, users: [alice, create(:user)]

    assert_enqueued_with(job: MandateJob, args: ->(args) { args.first == "LinkTitle::FetchForContent" }) do
      Conversation::Message::Create.(conversation, alice, "See https://example.com")
    end
  end

  test "tells the people in the conversation" do
    alice = create :user
    bob = create :user
    conversation = create :conversation, users: [alice, bob]

    Conversation::Message::Create.(conversation, alice, "Hello")

    assert_broadcasts ConversationsChannel.broadcasting_for(bob), 1
  end
end

require_relative '../base_test_case'

class API::Conversations::MessagesControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_conversation_messages_path, args: 1, method: :post
  guard_incorrect_token! :api_conversation_message_path, args: 2, method: :patch
  guard_incorrect_token! :api_conversation_message_path, args: 2, method: :delete

  setup do
    setup_user
    @other = create :user
    @conversation = create :conversation, users: [@current_user, @other]
  end

  test "create adds a reply" do
    post api_conversation_messages_path(@conversation), params: { content_markdown: "Hi *you*" }, headers: @headers, as: :json

    assert_response :created
    message = @conversation.messages.last
    assert_equal "Hi *you*", message.content_markdown
    assert_json_response({ message: SerializeConversationMessage.(message, @current_user) })
  end

  test "people outside the conversation can't see it" do
    conversation = create :conversation

    post api_conversation_messages_path(conversation), params: { content_markdown: "Hi" }, headers: @headers, as: :json

    assert_response :not_found
    assert_equal "conversation_not_found", response.parsed_body.dig("error", "type")
  end

  test "update edits the user's own message" do
    message = create :conversation_message, conversation: @conversation, user: @current_user

    patch api_conversation_message_path(@conversation, message), params: { content_markdown: "Changed" },
      headers: @headers, as: :json

    assert_response :ok
    assert_equal "Changed", message.reload.content_markdown
    assert message.edited?
    assert_json_response({ message: SerializeConversationMessage.(message, @current_user) })
  end

  test "update refuses other people's messages" do
    message = create :conversation_message, conversation: @conversation, user: @other

    patch api_conversation_message_path(@conversation, message), params: { content_markdown: "Changed" },
      headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "conversation_message_not_own", response.parsed_body.dig("error", "type")
    refute_equal "Changed", message.reload.content_markdown
  end

  test "update refuses a message from another conversation" do
    message = create :conversation_message, user: @current_user

    patch api_conversation_message_path(@conversation, message), params: { content_markdown: "Changed" },
      headers: @headers, as: :json

    assert_response :not_found
  end

  test "destroy deletes the user's own message" do
    message = create :conversation_message, conversation: @conversation, user: @current_user

    delete api_conversation_message_path(@conversation, message), headers: @headers, as: :json

    assert_response :ok
    refute Conversation::Message.exists?(message.id)
  end

  test "destroy refuses other people's messages" do
    message = create :conversation_message, conversation: @conversation, user: @other

    delete api_conversation_message_path(@conversation, message), headers: @headers, as: :json

    assert_response :forbidden
    assert Conversation::Message.exists?(message.id)
  end
end

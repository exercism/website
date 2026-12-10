require_relative '../base_test_case'

class API::Conversations::MessagesControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_conversation_messages_path, args: 1
  guard_incorrect_token! :api_conversation_messages_path, args: 1, method: :post
  guard_incorrect_token! :api_conversation_message_path, args: 2, method: :patch
  guard_incorrect_token! :api_conversation_message_path, args: 2, method: :delete

  setup do
    setup_user
    @other = create :user
    @conversation = create :conversation, users: [@current_user, @other]
  end

  test "index gives the messages before an id, and whether there are more" do
    conversation = @conversation
    messages = create_list(:conversation_message, 53, conversation:, user: @current_user)

    get api_conversation_messages_path(conversation, before: messages.last.id), headers: @headers, as: :json

    assert_response :ok
    assert_equal messages[2..51].map(&:id), response.parsed_body["messages"].pluck("id")
    assert response.parsed_body["meta"]["has_more"]

    get api_conversation_messages_path(conversation, before: messages[2].id), headers: @headers, as: :json

    assert_equal messages[0..1].map(&:id), response.parsed_body["messages"].pluck("id")
    refute response.parsed_body["meta"]["has_more"]
  end

  test "index gives the messages after an id" do
    conversation = @conversation
    messages = create_list(:conversation_message, 4, conversation:, user: @current_user)

    get api_conversation_messages_path(conversation, after: messages[0].id, limit: 2), headers: @headers, as: :json

    assert_equal messages[1..2].map(&:id), response.parsed_body["messages"].pluck("id")
    assert response.parsed_body["meta"]["has_more"]
  end

  test "index is missing for people outside the conversation" do
    conversation = create :conversation

    get api_conversation_messages_path(conversation), headers: @headers, as: :json

    assert_response :not_found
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

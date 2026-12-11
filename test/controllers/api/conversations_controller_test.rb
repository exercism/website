require_relative 'base_test_case'

class API::ConversationsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_conversations_path, method: :post
  guard_incorrect_token! :recipients_api_conversations_path
  guard_incorrect_token! :api_conversation_path, args: 1
  guard_incorrect_token! :api_conversations_path

  test "index gives the conversations with a message since a time, oldest message first" do
    setup_user
    old = create :conversation, users: [@current_user, create(:user)], last_message_at: 2.days.ago
    newer = create :conversation, users: [@current_user, create(:user)], last_message_at: 1.hour.ago
    newest = create :conversation, users: [@current_user, create(:user)], last_message_at: 1.minute.ago
    create :conversation, last_message_at: 1.minute.ago

    get api_conversations_path(updated_since: 1.day.ago.iso8601), headers: @headers, as: :json

    assert_response :ok
    assert_equal [newer.id, newest.id], response.parsed_body["conversations"].pluck("id")
    assert_equal JSON.parse(SerializeConversations.([newer.reload], @current_user).first.to_json),
      response.parsed_body["conversations"].first
    assert_equal newest.reload.last_message_at.iso8601(6), response.parsed_body.dig("meta", "next_updated_since")
    refute response.parsed_body.dig("meta", "has_more")

    get api_conversations_path, headers: @headers, as: :json
    assert_equal [old.id, newer.id, newest.id], response.parsed_body["conversations"].pluck("id")
  end

  test "index pages with its cursor" do
    setup_user
    conversations = [3, 2, 1].map do |hours|
      create :conversation, users: [@current_user, create(:user)], last_message_at: hours.hours.ago
    end

    get api_conversations_path(limit: 2), headers: @headers, as: :json
    assert_equal conversations.first(2).map(&:id), response.parsed_body["conversations"].pluck("id")
    assert response.parsed_body.dig("meta", "has_more")

    get api_conversations_path(limit: 2, updated_since: response.parsed_body.dig("meta", "next_updated_since")), headers: @headers,
      as: :json
    assert_equal [conversations.last.id], response.parsed_body["conversations"].pluck("id")
    refute response.parsed_body.dig("meta", "has_more")
  end

  test "index refuses a time that isn't ISO 8601" do
    setup_user

    get api_conversations_path(updated_since: "yesterday"), headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "conversation_invalid_time", response.parsed_body.dig("error", "type")
  end

  test "reading conversations and messages with a token marks nothing as read" do
    setup_user
    other = create :user
    conversation = create :conversation, users: [@current_user, other]
    message = create :conversation_message, conversation:, user: other
    conversation.update!(last_message_at: message.created_at)
    notification = create :conversation_message_notification, user: @current_user, status: :unread,
      params: { message_id: message.id, conversation_id: conversation.id, sender_handle: other.handle }

    get api_conversations_path, headers: @headers, as: :json
    get api_conversation_path(conversation), headers: @headers, as: :json
    get api_conversation_messages_path(conversation), headers: @headers, as: :json

    assert_equal [message.id], response.parsed_body["messages"].pluck("id")
    assert_equal 0, conversation.participants.find_by(user: @current_user).last_read_message_id
    assert notification.reload.unread?
  end

  test "show gives one conversation as the list shows it" do
    setup_user
    conversation = create :conversation, users: [@current_user, create(:user)]

    get api_conversation_path(conversation), headers: @headers, as: :json

    assert_response :ok
    assert_json_response({ conversation: SerializeConversations.([conversation], @current_user).first })
  end

  test "show is missing for people outside the conversation" do
    setup_user

    get api_conversation_path(create(:conversation)), headers: @headers, as: :json

    assert_response :not_found
  end

  test "recipients finds the people the user can message" do
    setup_user(create(:user, :maintainer))
    supermentor = create :user, :supermentor, handle: "sam"
    create :user, handle: "sammy"

    get recipients_api_conversations_path(q: "sa"), headers: @headers, as: :json

    assert_response :ok
    assert_json_response({ users: [SerializeConversationUser.(supermentor)] })
  end

  test "recipients finds nobody for people who can't start conversations" do
    setup_user
    create :user, :maintainer, handle: "sam"

    get recipients_api_conversations_path(q: "sa"), headers: @headers, as: :json

    assert_response :ok
    assert_json_response({ users: [] })
  end

  test "create starts a conversation" do
    setup_user(create(:user, :admin))
    alice = create :user, handle: "alice"

    post api_conversations_path, params: { handles: ["Alice"], content_markdown: "Hi Alice" }, headers: @headers, as: :json

    assert_response :created
    conversation = Conversation.last
    assert_json_response({ conversation: { id: conversation.id, links: { self: conversation_path(conversation) } } })
    assert_equal [@current_user, alice].map(&:id).sort, conversation.users.pluck(:id).sort
    assert_equal ["Hi Alice"], conversation.messages.pluck(:content_markdown)
  end

  test "create reuses the conversation these people have" do
    setup_user(create(:user, :admin))
    alice = create :user, handle: "alice"
    existing = create :conversation, users: [@current_user, alice]

    post api_conversations_path, params: { handles: ["alice"], content_markdown: "Again" }, headers: @headers, as: :json

    assert_response :created
    assert_equal existing.id, response.parsed_body.dig("conversation", "id")
  end

  test "create refuses recipients the user can't message" do
    setup_user(create(:user, :maintainer))
    create :user, handle: "student"

    post api_conversations_path, params: { handles: ["student"], content_markdown: "Hi" }, headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "conversation_not_allowed", response.parsed_body.dig("error", "type")
    assert_equal 0, Conversation.count
  end

  test "create refuses handles that don't exist" do
    setup_user(create(:user, :admin))
    create :user, handle: "alice"

    post api_conversations_path, params: { handles: %w[alice nobody], content_markdown: "Hi" }, headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "conversation_recipients_not_found", response.parsed_body.dig("error", "type")
  end

  test "create refuses an empty message" do
    setup_user(create(:user, :admin))
    create :user, handle: "alice"

    post api_conversations_path, params: { handles: ["alice"], content_markdown: "" }, headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "failed_validations", response.parsed_body.dig("error", "type")
    assert_equal 0, Conversation.count
  end
end

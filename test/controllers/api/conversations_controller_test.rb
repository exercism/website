require_relative 'base_test_case'

class API::ConversationsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_conversations_path, method: :post
  guard_incorrect_token! :recipients_api_conversations_path
  guard_incorrect_token! :api_conversations_path
  guard_incorrect_token! :api_conversation_path, args: 1
  guard_incorrect_token! :existing_api_conversations_path

  test "index pages through the user's conversations" do
    setup_user
    conversations = Array.new(31) do |i|
      create :conversation, users: [@current_user, create(:user)], last_message_at: i.hours.ago
    end
    create :conversation

    get api_conversations_path, headers: @headers, as: :json

    assert_response :ok
    assert_equal conversations.first(30).map(&:id), response.parsed_body["conversations"].pluck("id")
    assert response.parsed_body["meta"]["has_more"]

    get api_conversations_path(after: conversations[29].id), headers: @headers, as: :json

    assert_equal [conversations.last.id], response.parsed_body["conversations"].pluck("id")
    refute response.parsed_body["meta"]["has_more"]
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

  test "existing finds the conversation with exactly these people" do
    setup_user(create(:user, :admin))
    alice = create :user, handle: "alice"
    bob = create :user, handle: "bob"
    conversation = create :conversation, users: [@current_user, alice, bob]
    create :conversation, users: [@current_user, alice]

    get existing_api_conversations_path(handles: %w[bob Alice]), headers: @headers, as: :json

    assert_response :ok
    assert_equal conversation.id, response.parsed_body["conversation"]["id"]

    get existing_api_conversations_path(handles: %w[bob]), headers: @headers, as: :json

    assert_nil response.parsed_body["conversation"]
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

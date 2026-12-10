require_relative '../base_test_case'

class API::Conversations::ReadingsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_conversation_reading_path, args: 1, method: :patch

  test "records the reading and returns the unread conversations count" do
    setup_user
    other = create :user
    conversation = create :conversation, users: [@current_user, other]
    seen = create :conversation_message, conversation:, user: other
    create :conversation_message, conversation:, user: other
    elsewhere = create :conversation, users: [@current_user, create(:user)]
    create :conversation_message, conversation: elsewhere, user: elsewhere.users.where.not(id: @current_user.id).first

    patch api_conversation_reading_path(conversation), params: { message_id: seen.id }, headers: @headers, as: :json

    assert_response :ok
    assert_json_response({ unread_count: 1, unread_conversations_count: 2 })
    assert_equal seen.id, conversation.participants.find_by(user: @current_user).last_read_message_id
  end

  test "a message id that isn't a number reads nothing" do
    setup_user
    other = create :user
    conversation = create :conversation, users: [@current_user, other]
    message = create :conversation_message, conversation:, user: other

    patch api_conversation_reading_path(conversation), params: { message_id: [message.id] }, headers: @headers, as: :json

    assert_response :ok
    assert_equal 0, conversation.participants.find_by(user: @current_user).last_read_message_id
  end

  test "people outside the conversation can't record a reading" do
    setup_user
    conversation = create :conversation
    message = create :conversation_message, conversation:, user: conversation.users.first

    patch api_conversation_reading_path(conversation), params: { message_id: message.id }, headers: @headers, as: :json

    assert_response :not_found
  end
end

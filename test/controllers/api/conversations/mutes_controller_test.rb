require_relative '../base_test_case'

class API::Conversations::MutesControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_conversation_mute_path, args: 1, method: :post
  guard_incorrect_token! :api_conversation_mute_path, args: 1, method: :delete

  test "mutes and unmutes the conversation" do
    setup_user
    conversation = create :conversation, users: [@current_user, create(:user)]
    participant = conversation.participants.find_by(user: @current_user)

    post api_conversation_mute_path(conversation), headers: @headers, as: :json

    assert_response :ok
    assert_json_response({ muted: true })
    assert participant.reload.muted

    delete api_conversation_mute_path(conversation), headers: @headers, as: :json

    assert_response :ok
    assert_json_response({ muted: false })
    refute participant.reload.muted
  end

  test "people outside the conversation can't mute it" do
    setup_user
    conversation = create :conversation

    post api_conversation_mute_path(conversation), headers: @headers, as: :json

    assert_response :not_found
  end
end

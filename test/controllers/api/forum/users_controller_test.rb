require_relative "../base_test_case"

class API::Forum::UsersControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_users_autocomplete_path

  test "suggests users by handle" do
    setup_user
    match = create :user, handle: "rubyfan"

    get api_forum_users_autocomplete_path(q: "ruby"), headers: @headers, as: :json

    assert_response :ok
    assert_equal [{ "handle" => "rubyfan", "avatar_url" => match.avatar_url, "flair" => nil }], response.parsed_body["users"]
  end
end

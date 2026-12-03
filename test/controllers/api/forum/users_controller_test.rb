require_relative "../base_test_case"

class API::Forum::UsersControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_users_autocomplete_path

  test "suggests users by handle" do
    setup_user
    match = create :user, handle: "rubyfan"

    get api_forum_users_autocomplete_path(q: "ruby"), headers: @headers, as: :json

    expected = { "handle" => "rubyfan", "avatar_url" => match.avatar_url, "flair" => nil, "reputation" => "0", "profile_url" => nil }
    assert_equal [expected], response.parsed_body["users"]
    response.parsed_body["users"]
  end

  test "has its own allowance, apart from the site-wide limit" do
    setup_user
    Rails.cache.write("rate-limit:#{@current_user.id}", 60)

    get api_forum_users_autocomplete_path(q: "ruby"), headers: @headers, as: :json
    assert_response :ok

    Rails.cache.write("rate-limit:forum_autocomplete:#{@current_user.id}", 120)
    get api_forum_users_autocomplete_path(q: "ruby"), headers: @headers, as: :json
    assert_response :too_many_requests
  end
end

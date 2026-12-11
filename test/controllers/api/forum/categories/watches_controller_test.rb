require_relative "../../base_test_case"

class API::Forum::Categories::WatchesControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_category_watch_path, args: 1, method: :post
  guard_incorrect_token! :api_forum_category_watch_path, args: 1, method: :delete

  test "watches and unwatches a category" do
    setup_user
    category = Forum::Category.find(:programming)

    post api_forum_category_watch_path(category), headers: @headers, as: :json
    assert_response :ok
    assert_equal({ "is_watching" => true }, response.parsed_body)
    assert Forum::CategoryWatch.exists?(user: @current_user, category:)

    delete api_forum_category_watch_path(category), headers: @headers, as: :json
    assert_response :ok
    assert_equal({ "is_watching" => false }, response.parsed_body)
    refute Forum::CategoryWatch.exists?
  end

  test "the Moderators category is not found for anyone but moderators" do
    setup_user
    category = Forum::Category.find(:building_moderators)

    post api_forum_category_watch_path(category), headers: @headers, as: :json

    assert_response :not_found
    refute Forum::CategoryWatch.exists?
  end

  test "the Maintainer admins category is not found for a moderator" do
    setup_user(create(:user, roles: [:moderator]))

    post api_forum_category_watch_path(Forum::Category.find(:building_maintainer_admins)), headers: @headers, as: :json

    assert_response :not_found
  end

  test "a moderator can watch the Moderators category" do
    setup_user(create(:user, roles: [:moderator]))
    category = Forum::Category.find(:building_moderators)

    post api_forum_category_watch_path(category), headers: @headers, as: :json

    assert_response :ok
    assert Forum::CategoryWatch.exists?(user: @current_user, category:)
  end
end

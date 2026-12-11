require_relative "../../base_test_case"

class API::Forum::Categories::UnwatchesControllerTest < API::BaseTestCase
  test "stops watching the category without signing in" do
    thread = create :forum_thread
    category_watch = create(:forum_category_watch, category: thread.category)
    token = Forum::UnwatchToken.generate(category_watch.user, thread, thread.category)

    patch api_forum_category_unwatch_path(thread.category), params: { token: }, as: :json

    assert_response :ok
    assert_equal({ "is_watching" => false }, response.parsed_body)
    refute Forum::CategoryWatch.exists?(category_watch.id)
  end

  test "a token without a category, or for another category, changes nothing" do
    thread = create :forum_thread
    category_watch = create(:forum_category_watch, category: thread.category)
    user = category_watch.user

    patch api_forum_category_unwatch_path(thread.category),
      params: { token: Forum::UnwatchToken.generate(user, thread, nil) }, as: :json
    assert_response :not_found

    patch api_forum_category_unwatch_path(Forum::Category.find(:programming)),
      params: { token: Forum::UnwatchToken.generate(user, thread, thread.category) }, as: :json
    assert_response :not_found

    assert Forum::CategoryWatch.exists?(category_watch.id)
  end
end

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

  test "stops only the watch that the token names" do
    thread = create :forum_thread
    user = create :user
    whole = create(:forum_category_watch, user:, category: thread.category)
    filtered = create(:forum_category_watch, user:, category: thread.category, track: create(:track))
    token = Forum::UnwatchToken.generate(user, thread, thread.category, filtered.filter)

    patch api_forum_category_unwatch_path(thread.category), params: { token: }, as: :json

    assert_response :ok
    assert_equal [whole], Forum::CategoryWatch.all.to_a
  end

  test "a token from before watches had filters stops the whole category's watch" do
    thread = create :forum_thread
    user = create :user
    create(:forum_category_watch, user:, category: thread.category)
    filtered = create(:forum_category_watch, user:, category: thread.category, general: true)
    token = Forum::UnwatchToken.verifier.generate(
      { "user_id" => user.id, "thread_id" => thread.id, "category_key" => thread.category.key }, purpose: Forum::UnwatchToken::PURPOSE
    )

    patch api_forum_category_unwatch_path(thread.category), params: { token: }, as: :json

    assert_response :ok
    assert_equal [filtered], Forum::CategoryWatch.all.to_a
  end
end

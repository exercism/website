require_relative "../../base_test_case"

class API::Forum::Threads::UnwatchesControllerTest < API::BaseTestCase
  test "mutes the thread without signing in" do
    watch = create :forum_thread_watch
    token = Forum::UnwatchToken.generate(watch.user, watch.thread, nil)

    patch api_forum_thread_unwatch_path(watch.thread), params: { token: }, as: :json

    assert_response :ok
    assert_equal({ "is_watching" => false, "watchers_count" => 0 }, response.parsed_body)
    refute watch.reload.watching?
  end

  test "mutes a thread that the person hears about through its category" do
    thread = create :forum_thread
    category_watch = create(:forum_category_watch, category: thread.category)
    user = category_watch.user
    token = Forum::UnwatchToken.generate(user, thread, thread.category)

    patch api_forum_thread_unwatch_path(thread), params: { token: }, as: :json

    assert_response :ok
    refute Forum::ThreadWatch.find_by!(user:, thread:).watching?
    assert Forum::CategoryWatch.exists?(category_watch.id)
  end

  test "a bad token, or one for another thread, changes nothing" do
    watch = create :forum_thread_watch
    token = Forum::UnwatchToken.generate(watch.user, watch.thread, nil)

    patch api_forum_thread_unwatch_path(watch.thread), params: { token: "#{token}x" }, as: :json
    assert_response :not_found

    patch api_forum_thread_unwatch_path(create(:forum_thread)), params: { token: }, as: :json
    assert_response :not_found

    assert watch.reload.watching?
  end
end

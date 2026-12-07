require "test_helper"

class Forum::UnwatchesControllerTest < ActionDispatch::IntegrationTest
  test "shows the page without signing in, and changes nothing" do
    watch = create :forum_thread_watch
    token = Forum::UnwatchToken.generate(watch.user, watch.thread, nil)

    get forum_unwatch_path(token:)

    assert_response :ok
    assert_includes response.body, watch.thread.title
    assert_includes response.body, "Stop emails about this thread"
    assert watch.reload.watching?
  end

  test "mutes the thread" do
    watch = create :forum_thread_watch
    token = Forum::UnwatchToken.generate(watch.user, watch.thread, nil)

    patch forum_unwatch_path, params: { token:, what: "thread" }

    assert_redirected_to forum_unwatch_path(token:)
    refute watch.reload.watching?
  end

  test "stops watching the category, or mutes just the thread" do
    thread = create :forum_thread
    category_watch = create(:forum_category_watch, category: thread.category)
    user = category_watch.user
    token = Forum::UnwatchToken.generate(user, thread, thread.category)

    get forum_unwatch_path(token:)
    assert_includes response.body, "Stop watching #{thread.category.name}"

    patch forum_unwatch_path, params: { token:, what: "thread" }
    refute Forum::ThreadWatch.find_by!(user:, thread:).watching?
    assert Forum::CategoryWatch.exists?(category_watch.id)

    patch forum_unwatch_path, params: { token:, what: "category" }
    refute Forum::CategoryWatch.exists?(category_watch.id)
  end

  test "a bad token changes nothing" do
    watch = create :forum_thread_watch
    token = Forum::UnwatchToken.generate(watch.user, watch.thread, nil)

    patch forum_unwatch_path, params: { token: "#{token}x", what: "thread" }

    assert_response :not_found
    assert watch.reload.watching?
  end
end

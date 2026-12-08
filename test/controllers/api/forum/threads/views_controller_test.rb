require_relative "../../base_test_case"

class API::Forum::Threads::ViewsControllerTest < API::BaseTestCase
  test "counts an anonymous visitor's first view" do
    thread = create :forum_thread

    post api_forum_thread_views_path(thread), headers: { "CF-Connecting-IP" => "203.0.113.7" }

    assert_response :no_content
    assert_equal 1, thread.reload.views_count
    assert_equal 1, thread.anonymous_views.count
  end

  test "doesn't count a repeat view from the same IP" do
    thread = create :forum_thread

    2.times { post api_forum_thread_views_path(thread), headers: { "CF-Connecting-IP" => "203.0.113.7" } }

    assert_response :no_content
    assert_equal 1, thread.reload.views_count
  end

  test "doesn't count a signed-in visitor" do
    thread = create :forum_thread
    sign_in!

    post api_forum_thread_views_path(thread)

    assert_response :no_content
    assert_equal 0, thread.reload.views_count
  end

  test "404s for a thread in the Moderators category" do
    post api_forum_thread_views_path(create(:forum_thread, category: Forum::Category.find(:building_moderators)))

    assert_response :not_found
  end

  test "404s for a deleted thread" do
    post api_forum_thread_views_path(create(:forum_thread, deleted_at: Time.current))

    assert_response :not_found
  end
end

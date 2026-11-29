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
end

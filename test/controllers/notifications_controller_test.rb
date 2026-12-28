require "test_helper"

class NotificationsControllerTest < ActionDispatch::IntegrationTest
  test "index needs a signed-in user" do
    get notifications_path

    assert_response :redirect
  end

  test "index renders the list the URL asks for" do
    user = create :user
    sign_in!(user)
    forum = create(:forum_post_notification, user:, status: :unread)
    create(:mentor_started_discussion_notification, user:, status: :unread)

    get notifications_path(category: :forum, per_page: 10)

    assert_response :success
    assert_inertia_component "Notifications/Index"
    request = inertia.props[:request]
    assert_equal api_notifications_url, request[:endpoint]
    assert_equal({ category: "forum", perPage: "10" }, request[:query].to_h.symbolize_keys)
    assert_equal [forum.uuid], request[:options][:initialData][:results].pluck(:uuid)
    assert_equal mark_all_as_read_api_notifications_url, inertia.props[:links][:markAllAsRead]
  end
end

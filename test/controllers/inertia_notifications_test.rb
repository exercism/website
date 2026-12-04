require "test_helper"

# Opening a page marks that page's notifications as read. A plain XHR doesn't
# open a page, but an Inertia visit is an XHR that does.
class InertiaNotificationsTest < ActionDispatch::IntegrationTest
  XHR_HEADERS = { "X-Requested-With" => "XMLHttpRequest", "Accept" => "text/html, application/xhtml+xml" }.freeze

  setup do
    @user = create :user
    sign_in! @user
    discussion = create :mentor_discussion
    @notification = create :mentor_started_discussion_notification, status: :pending, user: @user, params: { discussion: }
    @notification.update_columns(path: about_path)
  end

  test "a full page load marks the page's notifications as read" do
    get about_path

    assert @notification.reload.read?
  end

  test "an Inertia visit marks the page's notifications as read" do
    get about_path, headers: XHR_HEADERS.merge("X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version)

    assert_response :ok
    assert_equal "true", response.headers["X-Inertia"]
    assert @notification.reload.read?
  end

  test "a plain XHR to the page does not" do
    get about_path, headers: XHR_HEADERS

    assert_response :ok
    assert @notification.reload.pending?
  end

  test "an Inertia visit also counts as a visit to the site" do
    @user.data.update_columns(last_visited_on: nil)

    get about_path, headers: XHR_HEADERS.merge("X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version)

    assert_equal Time.current.utc.to_date, @user.data.reload.last_visited_on
  end
end

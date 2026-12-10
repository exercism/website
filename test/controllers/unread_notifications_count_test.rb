require "test_helper"

# Opening a page marks that page's notifications as read, and the page's tab
# title and notifications badge leave them out of the unread count.
class UnreadNotificationsCountTest < ActionDispatch::IntegrationTest
  setup do
    @user = create :user
    sign_in! @user
    create :notification, user: @user, status: :unread
  end

  test "a HAML page's count leaves out the notifications it marks as read" do
    create(:notification, user: @user, status: :unread).update_columns(path: tracks_path)

    get tracks_path

    assert_select "title", /\A\(1\) /
    assert_select ".c-react-wrapper-dropdowns-notifications[data-react-data*='\"default_unread_count\":1']"
  end

  test "an Inertia page's count leaves out the notifications it marks as read" do
    create(:notification, user: @user, status: :unread).update_columns(path: about_path)

    get about_path

    assert_equal "(1) About Exercism", inertia.props.dig(:meta, :documentTitle)
    assert_select ".c-react-wrapper-dropdowns-notifications[data-react-data*='\"default_unread_count\":1']"
  end
end

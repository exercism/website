require "test_helper"

class MetaTagsHelperTest < ActionView::TestCase
  attr_accessor :current_user

  def user_signed_in? = current_user.present?

  test "document_title starts with the unread notification count" do
    self.current_user = create :user
    create :notification, user: current_user, status: :unread
    create :notification, user: current_user, status: :unread
    create :notification, user: current_user, status: :read

    assert_equal "(2) Exercism", document_title
    assert_equal "(2) Dashboard", document_title("Dashboard")
  end

  test "document_title keeps an HTML-safe title as it is" do
    self.current_user = create :user
    create :notification, user: current_user, status: :unread

    assert_equal "(1) Tom &amp; Jerry", document_title("Tom &amp; Jerry".html_safe)
  end

  test "document_title has no count without unread notifications" do
    self.current_user = create :user
    create :notification, user: current_user, status: :read

    assert_equal "Exercism", document_title
  end

  test "document_title shows 99+ for more than 99 unread notifications" do
    self.current_user = create :user
    Current.unread_notifications_count = 100

    assert_equal "(99+) Exercism", document_title
  end

  test "document_title has no count for a signed-out visitor" do
    assert_equal "Exercism", document_title
  end
end

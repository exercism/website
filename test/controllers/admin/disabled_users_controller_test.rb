require "test_helper"

class Admin::DisabledUsersControllerTest < ActionDispatch::IntegrationTest
  test "index: redirects maintainer admins" do
    sign_in!(create(:user, :maintainer_admin))

    get admin_disabled_users_path

    assert_redirected_to admin_root_path
  end

  test "index: redirects maintainers" do
    sign_in!(create(:user, :maintainer))

    get admin_disabled_users_path

    assert_redirected_to admin_root_path
  end

  test "index: lists only disabled users" do
    sign_in!(create(:user, :admin))
    create :user, handle: "disabled-one", disabled_at: Time.current
    create :user, handle: "active-one"

    get admin_disabled_users_path

    assert_response :success
    assert_select "td a", text: "disabled-one"
    assert_select "td a", text: "active-one", count: 0
    assert_select "form[action='/admin/disabled_users/disabled-one'] button", count: 1
  end

  test "create: disables a user" do
    sign_in!(create(:user, :admin))
    user = create :user, handle: "someone"

    post admin_disabled_users_path, params: { handle: " someone " }

    assert_redirected_to admin_disabled_users_path
    assert user.reload.disabled?
    assert_equal "someone is now disabled.", flash[:notice]
  end

  test "create: an admin can't disable themselves" do
    admin = create :user, :admin
    sign_in!(admin)

    post admin_disabled_users_path, params: { handle: admin.handle }

    assert_redirected_to admin_disabled_users_path
    refute admin.reload.disabled?
    assert flash[:alert].present?
  end

  test "create: handles an unknown handle" do
    sign_in!(create(:user, :admin))

    post admin_disabled_users_path, params: { handle: "nobody" }

    assert_redirected_to admin_disabled_users_path
    assert_equal 'Could not find a user with the handle "nobody".', flash[:alert]
  end

  test "create: redirects maintainer admins without changing anything" do
    sign_in!(create(:user, :maintainer_admin))
    user = create :user, handle: "someone"

    post admin_disabled_users_path, params: { handle: "someone" }

    assert_redirected_to admin_root_path
    refute user.reload.disabled?
  end

  test "destroy: enables a user" do
    sign_in!(create(:user, :admin))
    user = create :user, handle: "someone", disabled_at: Time.current

    delete admin_disabled_user_path("someone")

    assert_redirected_to admin_disabled_users_path
    refute user.reload.disabled?
  end

  test "destroy: redirects maintainer admins without changing anything" do
    sign_in!(create(:user, :maintainer_admin))
    user = create :user, handle: "someone", disabled_at: Time.current

    delete admin_disabled_user_path("someone")

    assert_redirected_to admin_root_path
    assert user.reload.disabled?
  end
end

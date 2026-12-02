require "test_helper"

class Moderation::UsersControllerTest < ActionDispatch::IntegrationTest
  test "index redirects if not signed in" do
    get moderation_users_path

    assert_response :redirect
  end

  test "index redirects regular users, staff, maintainers and maintainer admins" do
    [create(:user), create(:user, :staff), create(:user, :maintainer), create(:user, :maintainer_admin)].each do |user|
      sign_in!(user)

      get moderation_users_path

      assert_redirected_to root_path
    end
  end

  test "index succeeds for admins and moderators" do
    [create(:user, :admin), create(:user, roles: [:moderator])].each do |user|
      sign_in!(user)

      get moderation_users_path

      assert_response :success
    end
  end

  test "index lists disabled and shadow banned users with their buttons" do
    sign_in!(create(:user, roles: [:moderator]))
    create :user, handle: "disabled-one", disabled_at: Time.current
    create :user, handle: "banned-one", shadow_banned_at: Time.current
    create :user, handle: "both-one", disabled_at: Time.current, shadow_banned_at: Time.current
    create :user, handle: "active-one"

    get moderation_users_path

    assert_response :success
    assert_select "td a", text: "disabled-one"
    assert_select "td a", text: "banned-one"
    assert_select "td a", text: "both-one"
    assert_select "td a", text: "active-one", count: 0
    assert_select "form[action='/moderation/users/disabled-one/enable']", count: 1
    assert_select "form[action='/moderation/users/disabled-one/shadow_ban']", count: 1
    assert_select "form[action='/moderation/users/banned-one/unshadow_ban']", count: 1
    assert_select "form[action='/moderation/users/banned-one/disable']", count: 1
    assert_select "form[action='/moderation/users/both-one/enable']", count: 1
    assert_select "form[action='/moderation/users/both-one/unshadow_ban']", count: 1
  end

  test "index shows the 20 most recent actions" do
    moderator = create :user, roles: [:moderator]
    sign_in!(moderator)
    user = create :user, handle: "target"
    21.times { ModerationAction.create!(actor: moderator, user:, action: "disable") }

    get moderation_users_path

    assert_select "section h2", text: "Recent actions"
    assert_select "section table tbody tr", count: 20
  end

  test "create disables a user" do
    moderator = create :user, roles: [:moderator]
    sign_in!(moderator)
    user = create :user, handle: "someone"

    post moderation_users_path, params: { handle: " someone ", restriction: "disable" }

    assert_redirected_to moderation_users_path
    assert user.reload.disabled?
    assert_equal "someone is now disabled.", flash[:notice]
    assert_equal moderator, ModerationAction.last.actor
  end

  test "create shadow bans a user" do
    moderator = create :user, roles: [:moderator]
    sign_in!(moderator)
    user = create :user, handle: "someone"

    post moderation_users_path, params: { handle: "someone", restriction: "shadow_ban" }

    assert_redirected_to moderation_users_path
    assert user.reload.shadow_banned?
    assert_equal moderator.id, user.shadow_banned_by_id
  end

  test "create refuses iHiD" do
    sign_in!(create(:user, roles: [:moderator]))
    ihid = create :user, id: User::IHID_USER_ID, handle: "ihid"

    post moderation_users_path, params: { handle: "ihid", restriction: "disable" }
    assert_equal "That user cannot be restricted.", flash[:alert]
    post moderation_users_path, params: { handle: "ihid", restriction: "shadow_ban" }
    assert_equal "That user cannot be restricted.", flash[:alert]

    refute ihid.reload.disabled?
    refute ihid.shadow_banned?
  end

  test "create refuses restricting yourself" do
    moderator = create :user, roles: [:moderator]
    sign_in!(moderator)

    post moderation_users_path, params: { handle: moderator.handle, restriction: "disable" }

    assert_redirected_to moderation_users_path
    assert_equal "That user cannot be restricted.", flash[:alert]
    refute moderator.reload.disabled?
  end

  test "create handles an unknown handle" do
    sign_in!(create(:user, roles: [:moderator]))

    post moderation_users_path, params: { handle: "nobody", restriction: "disable" }

    assert_redirected_to moderation_users_path
    assert_equal 'Could not find a user with the handle "nobody".', flash[:alert]
  end

  test "create needs a restriction" do
    sign_in!(create(:user, roles: [:moderator]))
    user = create :user, handle: "someone"

    post moderation_users_path, params: { handle: "someone" }

    assert_equal "Choose a restriction.", flash[:alert]
    refute user.reload.disabled?
  end

  test "enable, disable, shadow_ban and unshadow_ban change the user" do
    sign_in!(create(:user, roles: [:moderator]))
    user = create :user, handle: "someone", disabled_at: Time.current, shadow_banned_at: Time.current

    post enable_moderation_user_path("someone")
    refute user.reload.disabled?
    post unshadow_ban_moderation_user_path("someone")
    refute user.reload.shadow_banned?
    post disable_moderation_user_path("someone")
    assert user.reload.disabled?
    post shadow_ban_moderation_user_path("someone")
    assert user.reload.shadow_banned?
    assert_equal %w[enable unshadow_ban disable shadow_ban], ModerationAction.order(:id).pluck(:action)
  end

  test "actions redirect maintainer admins without changing anything" do
    sign_in!(create(:user, :maintainer_admin))
    user = create :user, handle: "someone"

    post disable_moderation_user_path("someone")

    assert_redirected_to root_path
    refute user.reload.disabled?
  end

  test "the old urls redirect to the new page" do
    sign_in!(create(:user, roles: [:moderator]))

    get "/moderation/shadow_banned_users"
    assert_redirected_to "/moderation/users"
    get "/admin/disabled_users"
    assert_redirected_to "/moderation/users"
  end
end

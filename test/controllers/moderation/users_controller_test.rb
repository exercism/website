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

  test "index lists restricted users with a badge and the buttons for their status" do
    sign_in!(create(:user, roles: [:moderator]))
    create :user, handle: "disabled-one", moderation_status: :disabled
    create :user, handle: "banned-one", moderation_status: :shadow_banned
    create :user, handle: "pending-one", moderation_status: :pending
    create :user, handle: "active-one"

    get moderation_users_path

    assert_response :success
    assert_select "td a", text: "disabled-one"
    assert_select "td a", text: "banned-one"
    assert_select "td a", text: "pending-one"
    assert_select "td a", text: "active-one", count: 0
    assert_select "span.c-admin-badge", text: "Pending", count: 1
    assert_select "span.c-admin-badge", text: "Shadow banned", count: 1
    assert_select "span.c-admin-badge", text: "Disabled", count: 1
    assert_select "form[action='/moderation/users/pending-one/approve']", count: 1
    assert_select "form[action='/moderation/users/pending-one/shadow_ban']", count: 1
    assert_select "form[action='/moderation/users/pending-one/disable']", count: 1
    assert_select "form[action='/moderation/users/pending-one/enable']", count: 0
    assert_select "form[action='/moderation/users/banned-one/unshadow_ban']", count: 1
    assert_select "form[action='/moderation/users/banned-one/disable']", count: 1
    assert_select "form[action='/moderation/users/banned-one/shadow_ban']", count: 0
    assert_select "form[action='/moderation/users/disabled-one/enable']", count: 1
    assert_select "form[action='/moderation/users/disabled-one/shadow_ban']", count: 1
    assert_select "form[action='/moderation/users/disabled-one/disable']", count: 0
  end

  test "index shows the reason of recent actions" do
    moderator = create :user, roles: [:moderator]
    sign_in!(moderator)
    user = create :user, handle: "target"
    ModerationAction.create!(actor: moderator, user:, action: "pending", reason: "Spam links")

    get moderation_users_path

    assert_select "section table tbody td", text: "Spam links"
  end

  test "index shows the 20 most recent actions" do
    moderator = create :user, roles: [:moderator]
    sign_in!(moderator)
    user = create :user, handle: "target"
    21.times { ModerationAction.create!(actor: moderator, user:, action: "disabled") }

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

    post moderation_users_path, params: { handle: "someone", restriction: "shadow_ban", reason: "Abuse" }

    assert_redirected_to moderation_users_path
    assert user.reload.shadow_banned?
    assert user.moderation_shadow_banned?
    assert_equal "Abuse", ModerationAction.last.reason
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

  test "approve, enable, disable, shadow_ban and unshadow_ban change the status" do
    sign_in!(create(:user, roles: [:moderator]))
    user = create :user, handle: "someone", moderation_status: :pending

    post approve_moderation_user_path("someone")
    assert user.reload.moderation_none?
    post disable_moderation_user_path("someone")
    assert user.reload.disabled?
    post enable_moderation_user_path("someone")
    assert user.reload.moderation_none?
    post shadow_ban_moderation_user_path("someone")
    assert user.reload.moderation_shadow_banned?
    post unshadow_ban_moderation_user_path("someone")
    assert user.reload.moderation_none?
    assert_equal %w[none disabled none shadow_banned none], ModerationAction.order(:id).pluck(:action)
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

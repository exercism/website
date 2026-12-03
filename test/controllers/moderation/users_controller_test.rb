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

  test "index lists disabled users with an Enable button" do
    sign_in!(create(:user, roles: [:moderator]))
    create :user, handle: "disabled-one", moderation_status: :disabled
    create :user, handle: "approved-one", moderation_status: :approved
    create :user, handle: "purgatory-one", moderation_status: :purgatory
    create :user, handle: "active-one"

    get moderation_users_path

    assert_response :success
    assert_select "h1", text: "Naughty Users"
    assert_select "td a", text: "disabled-one"
    %w[approved-one purgatory-one active-one].each { |handle| assert_select "td a", text: handle, count: 0 }
    assert_select "form[action='/moderation/users/disabled-one/reverse']", count: 1
    assert_select "form[action='/moderation/users/disabled-one/approve']", count: 0
  end

  test "index shows the reason of recent actions" do
    moderator = create :user, roles: [:moderator]
    sign_in!(moderator)
    user = create :user, handle: "target"
    ModerationAction.create!(actor: moderator, user:, action: "purgatory", reason: "Spam links")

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

    post moderation_users_path, params: { handle: " someone " }

    assert_redirected_to moderation_users_path
    assert user.reload.disabled?
    assert_equal "someone is now disabled.", flash[:notice]
    assert_equal moderator, ModerationAction.last.actor
  end

  test "create records the reason" do
    sign_in!(create(:user, roles: [:moderator]))
    user = create :user, handle: "someone"

    post moderation_users_path, params: { handle: "someone", reason: "Spam" }

    assert user.reload.disabled?
    assert_equal "Spam", ModerationAction.last.reason
  end

  test "create refuses iHiD" do
    sign_in!(create(:user, roles: [:moderator]))
    ihid = create :user, id: User::IHID_USER_ID, handle: "ihid"

    post moderation_users_path, params: { handle: "ihid" }
    assert_equal "That user cannot be restricted.", flash[:alert]

    refute ihid.reload.disabled?
  end

  test "create refuses restricting yourself" do
    moderator = create :user, roles: [:moderator]
    sign_in!(moderator)

    post moderation_users_path, params: { handle: moderator.handle }

    assert_redirected_to moderation_users_path
    assert_equal "That user cannot be restricted.", flash[:alert]
    refute moderator.reload.disabled?
  end

  test "create handles an unknown handle" do
    sign_in!(create(:user, roles: [:moderator]))

    post moderation_users_path, params: { handle: "nobody" }

    assert_redirected_to moderation_users_path
    assert_equal 'Could not find a user with the handle "nobody".', flash[:alert]
  end

  test "approve, disable and reverse change the status" do
    sign_in!(create(:user, roles: [:moderator]))
    user = create :user, handle: "someone", moderation_status: :purgatory

    post approve_moderation_user_path("someone")
    assert user.reload.moderation_approved?
    post reverse_moderation_user_path("someone")
    assert user.reload.moderation_none?
    post disable_moderation_user_path("someone")
    assert user.reload.disabled?
    post reverse_moderation_user_path("someone")
    assert user.reload.moderation_none?
    assert_equal %w[approved none disabled none], ModerationAction.order(:id).pluck(:action)
  end

  test "actions redirect maintainer admins without changing anything" do
    sign_in!(create(:user, :maintainer_admin))
    user = create :user, handle: "someone"

    post disable_moderation_user_path("someone")

    assert_redirected_to root_path
    refute user.reload.disabled?
  end

  test "actions return to the page they were made from" do
    sign_in!(create(:user, roles: [:moderator]))
    create :user, handle: "someone"

    post disable_moderation_user_path("someone"), headers: { "HTTP_REFERER" => "http://test.exercism.org/moderation/review/users" }

    assert_redirected_to "http://test.exercism.org/moderation/review/users"
  end

  test "actions ignore a referer on another site" do
    sign_in!(create(:user, roles: [:moderator]))
    create :user, handle: "someone"

    post approve_moderation_user_path("someone"), headers: { "HTTP_REFERER" => "http://evil.example/page" }

    assert_redirected_to moderation_users_path
  end

  test "the old urls redirect to the new pages" do
    sign_in!(create(:user, roles: [:moderator]))

    get "/moderation/shadow_banned_users"
    assert_redirected_to "/moderation/users"
    get "/admin/disabled_users"
    assert_redirected_to "/moderation/users"
    get "/moderation"
    assert_redirected_to "/moderation/review/users"
    get "/moderation/review"
    assert_redirected_to "/moderation/review/users"
  end

  test "approving a user goes through Moderation::ApproveUser and approves their flagged content" do
    create :user, :system
    sign_in!(create(:user, roles: [:moderator]))
    user = create :user, handle: "flagged-one", roles: []
    comment = create :solution_comment, author: user
    Moderation::Flag.(comment.content_markdown, user, jev_flagged, record: comment)

    post approve_moderation_user_path("flagged-one")

    assert user.reload.moderation_approved?
    assert comment.reload.moderation_approved?
    assert_empty ModerationItem.open_items
  end

  test "disabling a user disables them and resolves their items" do
    create :user, :system
    sign_in!(create(:user, roles: [:moderator]))
    user = create :user, handle: "flagged-one", roles: []
    Moderation::FlagUser.(user, jev_flagged)

    post disable_moderation_user_path("flagged-one")

    assert user.reload.disabled?
    assert_empty ModerationItem.open_items
  end
end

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

  test "index lists users in purgatory with their activity and the approved and disabled users with their buttons" do
    sign_in!(create(:user, roles: [:moderator]))
    create :user, handle: "disabled-one", moderation_status: :disabled
    create :user, handle: "approved-one", moderation_status: :approved
    purgatory = create :user, handle: "purgatory-one", moderation_status: :purgatory
    create :user, handle: "active-one"
    ModerationAction.create!(actor: create(:user, :system), user: purgatory, action: "purgatory", reason: "Casino links")

    get moderation_users_path

    assert_response :success
    %w[disabled-one approved-one purgatory-one].each { |handle| assert_select "td a", text: handle }
    assert_select "td a", text: "active-one", count: 0
    assert_select "td li", text: /Casino links/
    assert_select "span.c-admin-badge", text: "Approved", count: 1
    assert_select "span.c-admin-badge", text: "Disabled", count: 1
    assert_select "form[action='/moderation/users/purgatory-one/approve']", count: 1
    assert_select "form[action='/moderation/users/purgatory-one/disable']", count: 1
    assert_select "form[action='/moderation/users/approved-one/reverse']", count: 1
    assert_select "form[action='/moderation/users/approved-one/disable']", count: 1
    assert_select "form[action='/moderation/users/disabled-one/reverse']", count: 1
    assert_select "form[action='/moderation/users/disabled-one/approve']", count: 1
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

    post moderation_users_path, params: { handle: " someone ", decision: "disable" }

    assert_redirected_to moderation_users_path
    assert user.reload.disabled?
    assert_equal "someone is now disabled.", flash[:notice]
    assert_equal moderator, ModerationAction.last.actor
  end

  test "create approves a user" do
    sign_in!(create(:user, roles: [:moderator]))
    user = create :user, handle: "someone"

    post moderation_users_path, params: { handle: "someone", decision: "approve", reason: "Known" }

    assert_redirected_to moderation_users_path
    assert user.reload.moderation_approved?
    assert_equal "Known", ModerationAction.last.reason
  end

  test "create refuses iHiD" do
    sign_in!(create(:user, roles: [:moderator]))
    ihid = create :user, id: User::IHID_USER_ID, handle: "ihid"

    post moderation_users_path, params: { handle: "ihid", decision: "disable" }
    assert_equal "That user cannot be restricted.", flash[:alert]

    refute ihid.reload.disabled?
  end

  test "create refuses restricting yourself" do
    moderator = create :user, roles: [:moderator]
    sign_in!(moderator)

    post moderation_users_path, params: { handle: moderator.handle, decision: "disable" }

    assert_redirected_to moderation_users_path
    assert_equal "That user cannot be restricted.", flash[:alert]
    refute moderator.reload.disabled?
  end

  test "create handles an unknown handle" do
    sign_in!(create(:user, roles: [:moderator]))

    post moderation_users_path, params: { handle: "nobody", decision: "disable" }

    assert_redirected_to moderation_users_path
    assert_equal 'Could not find a user with the handle "nobody".', flash[:alert]
  end

  test "create needs a decision" do
    sign_in!(create(:user, roles: [:moderator]))
    user = create :user, handle: "someone"

    post moderation_users_path, params: { handle: "someone" }

    assert_equal "Choose approve or disable.", flash[:alert]
    refute user.reload.disabled?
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

  test "the old urls redirect to the new page" do
    sign_in!(create(:user, roles: [:moderator]))

    get "/moderation/shadow_banned_users"
    assert_redirected_to "/moderation/users"
    get "/admin/disabled_users"
    assert_redirected_to "/moderation/users"
  end

  test "approving a user goes through Moderation::ApproveUser and approves their flagged content" do
    create :user, :system
    sign_in!(create(:user, roles: [:moderator]))
    user = create :user, handle: "flagged-one", roles: []
    comment = create :solution_comment, author: user
    Moderation::Flag.(comment, source: :jev, reason: "Spam")

    post approve_moderation_user_path("flagged-one")

    assert user.reload.moderation_approved?
    assert comment.reload.moderation_approved?
    assert_empty ModerationItem.open_items
  end

  test "disabling a user disables them and resolves their items" do
    create :user, :system
    sign_in!(create(:user, roles: [:moderator]))
    user = create :user, handle: "flagged-one", roles: []
    Moderation::FlagUser.(user, source: :jev, reason: "Spam")

    post disable_moderation_user_path("flagged-one")

    assert user.reload.disabled?
    assert_empty ModerationItem.open_items
  end

  test "index lists open items with reasons, snapshots, reporter history and decision buttons" do
    create :user, :system
    sign_in!(create(:user, roles: [:moderator]))
    reporter = create :user, handle: "the-reporter", roles: [:staff]
    author = create :user, handle: "the-author", roles: [:staff]
    comment = create :solution_comment, author:, content_markdown: "Offensive words"
    Moderation::ReportContent.(comment, reporter, "Rude")
    dismissed = Moderation::CreateReviewItem.(create(:solution_comment, author:), author, :report, reporter:, reason: "Wrong")
    dismissed.close!(state: :dismissed, actor: reporter)
    mentor = create :user, handle: "maturing-mentor", roles: []
    mentor.data.update!(insiders_status: :active)
    Moderation::CreateReviewItem.(mentor, mentor, :jev, reason: "Jev flagged this", flagged_question: :spam,
      text: "Mentor's first reply")
    purgatory = create :user, handle: "in-purgatory", roles: []
    Moderation::FlagUser.(purgatory, source: :jev, reason: "Casino links", text: "Play now")

    get moderation_users_path

    assert_response :success
    assert_select "pre", text: "Offensive words"
    assert_select "td", text: /Rude/
    assert_select "td", text: /2 reports, 1 dismissed/
    item = ModerationItem.find_by(subject: comment)
    assert_select "form[action='#{approve_moderation_item_path(item)}']"
    assert_select "form[action='#{reject_moderation_item_path(item)}']"
    assert_select "form[action='#{dismiss_moderation_item_path(item)}']", count: 0
    assert_select "form[action='#{dismiss_moderation_item_path(ModerationItem.find_by(subject: mentor))}']"
    assert_select "pre", text: "Mentor's first reply"
    assert_select "td a", text: "maturing-mentor"
    assert_select "td", text: /Casino links/
    assert_select "pre", text: "Play now"
  end
end

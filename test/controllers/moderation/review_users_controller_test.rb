require "test_helper"

class Moderation::ReviewUsersControllerTest < ActionDispatch::IntegrationTest
  test "redirects if not signed in" do
    get moderation_review_users_path

    assert_response :redirect
  end

  test "redirects regular users, staff, maintainers and maintainer admins" do
    [create(:user), create(:user, :staff), create(:user, :maintainer), create(:user, :maintainer_admin)].each do |user|
      sign_in!(user)

      get moderation_review_users_path

      assert_redirected_to root_path
    end
  end

  test "succeeds for admins and moderators" do
    [create(:user, :admin), create(:user, roles: [:moderator])].each do |user|
      sign_in!(user)

      get moderation_review_users_path

      assert_response :success
    end
  end

  test "lists users in purgatory with their activity and buttons" do
    sign_in!(create(:user, roles: [:moderator]))
    purgatory = create :user, handle: "purgatory-one", moderation_status: :purgatory
    create :user, handle: "approved-one", moderation_status: :approved
    ModerationAction.create!(actor: create(:user, :system), user: purgatory, action: "purgatory", reason: "Casino links")

    get moderation_review_users_path

    assert_response :success
    assert_select "h1", text: "Users to check"
    assert_select "article h3", text: /purgatory-one\s+is in purgatory/
    assert_select "article h3 a", text: "approved-one", count: 0
    assert_select "ul.activity li", text: /Casino links/
    assert_select "form[action='/moderation/users/purgatory-one/approve']", count: 1
    assert_select "form[action='/moderation/users/purgatory-one/disable']", count: 1
  end

  test "lists flagged users with reasons, snapshots and decision buttons, and no post buttons" do
    create :user, :system
    sign_in!(create(:user, roles: [:moderator]))
    mentor = create :user, handle: "maturing-mentor", roles: []
    mentor.data.update!(insiders_status: :active)
    mentor_item = Moderation::CreateReviewItem.(mentor, mentor, jev_flagged, text: "Mentor's first reply")
    purgatory = create :user, handle: "in-purgatory", roles: []
    Moderation::FlagUser.(purgatory, jev_flagged(:inappropriate), text: "Play now")
    comment = create :solution_comment, author: create(:user, roles: []), content_markdown: "Offensive words"
    Moderation::Flag.(comment.content_markdown, comment.author, jev_flagged, record: comment)

    get moderation_review_users_path

    assert_response :success
    assert_select "article h3", text: /maturing-mentor\s+was flagged/
    assert_select ".reason p", text: "Jev flagged maturing-mentor's first reply to a mentoring request as spam (score 0.9)."
    assert_select "pre", text: "Mentor's first reply"
    assert_select ".reason p", text: /in-purgatory's first reply to a mentoring request as inappropriate/
    assert_select "pre", text: "Play now"
    post_item = ModerationItem.find_by(subject: comment)
    assert_select "form[action='#{approve_moderation_item_path(post_item)}']", count: 0
    assert_select "form[action='#{dismiss_moderation_item_path(mentor_item)}']"
  end
end

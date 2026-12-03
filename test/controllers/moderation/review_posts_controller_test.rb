require "test_helper"

class Moderation::ReviewPostsControllerTest < ActionDispatch::IntegrationTest
  test "redirects if not signed in" do
    get moderation_review_posts_path

    assert_response :redirect
  end

  test "redirects regular users, staff, maintainers and maintainer admins" do
    [create(:user), create(:user, :staff), create(:user, :maintainer), create(:user, :maintainer_admin)].each do |user|
      sign_in!(user)

      get moderation_review_posts_path

      assert_redirected_to root_path
    end
  end

  test "succeeds for admins and moderators, including when empty" do
    [create(:user, :admin), create(:user, roles: [:moderator])].each do |user|
      sign_in!(user)

      get moderation_review_posts_path

      assert_response :success
      assert_select ".c-admin-empty", text: "No posts are waiting for a decision."
    end
  end

  test "lists flagged posts with reasons, snapshots, reporter history and decision buttons" do
    create :user, :system
    sign_in!(create(:user, roles: [:moderator]))
    reporter = create :user, handle: "the-reporter", roles: [:staff]
    author = create :user, handle: "the-author", roles: [:staff]
    comment = create :solution_comment, author:, content_markdown: "Offensive words"
    Moderation::ReportContent.(comment, reporter, "Rude")
    dismissed = Moderation::CreateReviewItem.(create(:solution_comment, author:), author, report_cause(reporter:, reason: "Wrong"))
    dismissed.close!(state: :dismissed, actor: reporter)
    purgatory = create :user, handle: "in-purgatory", roles: []
    Moderation::FlagUser.(purgatory, jev_flagged(:inappropriate), text: "Play now")

    get moderation_review_posts_path

    assert_response :success
    assert_select "h1", text: "Posts to check"
    assert_select "pre", text: "Offensive words"
    assert_select "h2", text: /Solution comment by\s+the-author/
    assert_select "ul.reasons p", text: "Reported by the-reporter: Rude"
    assert_select "p.history", text: "the-reporter has made 2 reports. 1 was dismissed."
    item = ModerationItem.find_by(subject: comment)
    assert_select "form[action='#{approve_moderation_item_path(item)}']"
    assert_select "form[action='#{reject_moderation_item_path(item)}']"
    assert_select "form[action='#{dismiss_moderation_item_path(item)}']", count: 0
    assert_select "pre", text: "Play now", count: 0
  end
end

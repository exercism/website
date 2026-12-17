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

  test "renders the Inertia page with the admin sidebar for admins and moderators" do
    [create(:user, :admin), create(:user, roles: [:moderator])].each do |user|
      sign_in!(user)

      get moderation_review_users_path

      assert_response :success
      assert_inertia_component "Moderation/ReviewUsers/Index"
      assert_select "link[rel=stylesheet][href*=admin]"
      selected = inertia.props[:adminNav][:groups].flat_map { |group| group[:items] }.select { |item| item[:isSelected] }
      assert_equal ["Users to check"], selected.pluck(:title)
    end
  end

  test "lists users in purgatory with their history and links" do
    sign_in!(create(:user, roles: [:moderator]))
    purgatory = create :user, handle: "purgatory-one", moderation_status: :purgatory
    create :user_profile, user: purgatory
    create :user, handle: "approved-one", moderation_status: :approved
    ModerationAction.create!(actor: create(:user, :system), user: purgatory, action: "purgatory", reason: "Casino links")

    get moderation_review_users_path

    users = inertia.props[:users]
    assert_equal ["purgatory-one"], users[:inPurgatory].pluck(:handle)
    assert_empty users[:flagged]
    user = users[:inPurgatory].first
    assert user[:isInPurgatory]
    assert_equal ["Casino links"], user[:actions].pluck(:reason)
    assert_equal(
      {
        profile: "/profiles/purgatory-one",
        approve: "/api/v2/moderation/users/purgatory-one/approve",
        disable: "/api/v2/moderation/users/purgatory-one/disable",
        dismiss: nil
      },
      user[:links].deep_symbolize_keys
    )
  end

  test "has no profile link for a flagged user or a user in purgatory without a public profile" do
    create :user, :system
    sign_in!(create(:user, roles: [:moderator]))
    purgatory = create :user, handle: "in-purgatory", roles: []
    Moderation::FlagUser.(purgatory, jev_flagged(:inappropriate), text: "Play now")
    flagged = maturing_user
    Moderation::CreateReviewItem.(flagged, flagged, jev_flagged, text: "First reply")

    get moderation_review_users_path

    users = inertia.props[:users]
    assert_nil users[:inPurgatory].sole.dig(:links, :profile)
    assert_nil users[:flagged].sole.dig(:links, :profile)
  end

  test "lists flagged users with the item to dismiss, and leaves out items about posts" do
    create :user, :system
    sign_in!(create(:user, roles: [:moderator]))
    mentor = maturing_user
    mentor_item = Moderation::CreateReviewItem.(mentor, mentor, jev_flagged, text: "Mentor's first reply")
    purgatory = create :user, handle: "in-purgatory", roles: []
    Moderation::FlagUser.(purgatory, jev_flagged(:inappropriate), text: "Play now")
    comment = create :solution_comment, author: maturing_user, content_markdown: "Offensive words"
    Moderation::Flag.(comment.content_markdown, comment.author, jev_flagged, record: comment)

    get moderation_review_users_path

    users = inertia.props[:users]
    assert_equal ["in-purgatory"], users[:inPurgatory].pluck(:handle)
    assert_equal ["Play now"], users[:inPurgatory].first[:reasons].pluck(:content)
    assert_equal [mentor.handle], users[:flagged].pluck(:handle)
    flagged = users[:flagged].first
    refute flagged[:isInPurgatory]
    assert_equal "maturing", flagged[:trustLevel]
    assert_equal dismiss_api_moderation_item_path(mentor_item), flagged[:links][:dismiss]
    reason = flagged[:reasons].first
    assert_equal ["jev", "spam", 0.9, "Mentor's first reply", nil],
      reason.values_at(:source, :flaggedQuestion, :score, :content, :record)
  end

  test "a partial reload leaves out the head tags" do
    sign_in!(create(:user, roles: [:moderator]))
    get moderation_review_users_path

    inertia_reload_except(:meta)

    assert_equal_arrays %w[adminNav errors users], inertia.props.keys
  end
end

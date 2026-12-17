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

  test "renders the Inertia page with the admin sidebar for admins and moderators" do
    [create(:user, :admin), create(:user, roles: [:moderator])].each do |user|
      sign_in!(user)

      get moderation_review_posts_path

      assert_response :success
      assert_inertia_component "Moderation/ReviewPosts/Index"
      assert_select "link[rel=stylesheet][href*=admin]"
      selected = inertia.props[:adminNav][:groups].flat_map { |group| group[:items] }.select { |item| item[:isSelected] }
      assert_equal ["Posts to check"], selected.pluck(:title)
    end
  end

  test "has no posts when nothing is flagged" do
    sign_in!(create(:user, roles: [:moderator]))

    get moderation_review_posts_path

    assert_empty inertia.props[:posts]
  end

  test "lists posts in the Maintainer admins area only for moderators who can see it" do
    create :user, :system
    thread = create :forum_thread, category: Forum::Category.find(:building_maintainer_admins)
    forum_post = create :forum_post, thread:, user: create(:user, roles: [:maintainer_admin]), content_markdown: "Admins only"
    Moderation::ReportContent.(forum_post, create(:user, roles: [:maintainer_admin]), "Rude")

    sign_in!(create(:user, roles: [:moderator]))
    get moderation_review_posts_path
    assert_empty inertia.props[:posts]
    assert_equal 0, posts_to_check_count

    sign_in!(create(:user, roles: %i[moderator maintainer_admin]))
    get moderation_review_posts_path
    assert_equal ["Admins only"], inertia.props[:posts].pluck(:content)
    assert_equal 1, posts_to_check_count
  end

  test "has no profile links for an author or a reporter without a public profile" do
    create :user, :system
    sign_in!(create(:user, roles: [:moderator]))
    comment = create :solution_comment, author: create(:user, roles: [:staff])
    Moderation::ReportContent.(comment, create(:user, roles: [:staff]), "Rude")

    get moderation_review_posts_path

    card = inertia.props[:posts].sole
    assert_nil card.dig(:author, :links, :profile)
    assert_nil card[:reasons].sole.dig(:reporter, :links, :profile)
  end

  test "lists flagged posts with reasons, the text as flagged, the reporter's history and links" do
    create :user, :system
    sign_in!(create(:user, roles: [:moderator]))
    reporter = create :user, handle: "the-reporter", roles: [:staff]
    author = create :user, handle: "the-author", roles: [:staff]
    [reporter, author].each { |user| create :user_profile, user: }
    comment = create :solution_comment, author:, content_markdown: "Offensive words"
    Moderation::ReportContent.(comment, reporter, "Rude")
    dismissed = Moderation::CreateReviewItem.(create(:solution_comment, author:), author, report_cause(reporter:, reason: "Wrong"))
    dismissed.close!(state: :dismissed, actor: reporter)
    purgatory = create :user, handle: "in-purgatory", roles: []
    Moderation::FlagUser.(purgatory, jev_flagged(:inappropriate), text: "Play now")
    comment.update!(content_markdown: "Edited since")

    get moderation_review_posts_path

    item = ModerationItem.find_by(subject: comment)
    assert_inertia_props(
      posts: [{
        id: item.id,
        label: "Solution comment",
        context: comment.moderation_context,
        postedAt: comment.created_at.iso8601,
        content: "Offensive words",
        flaggedAt: item.created_at.iso8601,
        rejectConsequence: "hidden",
        replacedText: nil,
        author: { handle: "the-author", avatarUrl: author.avatar_url, links: { profile: "/profiles/the-author" } },
        reasons: [{
          id: item.id,
          source: "report",
          reason: "Rude",
          flaggedQuestion: nil,
          score: nil,
          content: "Offensive words",
          context: comment.moderation_context,
          record: { label: "Solution comment", url: comment.moderation_url, postedAt: comment.created_at.iso8601 },
          reporter: {
            handle: "the-reporter",
            numReports: 2,
            numDismissedReports: 1,
            links: { profile: "/profiles/the-reporter" }
          },
          createdAt: item.created_at.iso8601
        }],
        links: {
          context: comment.moderation_url,
          approve: approve_api_moderation_item_path(item),
          reject: reject_api_moderation_item_path(item),
          disableAuthor: disable_api_moderation_user_path("the-author", content_type: "Solution::Comment", content_id: comment.id)
        }
      }]
    )
  end

  test "lists a reported forum post with a link to it in its thread" do
    create :user, :system
    sign_in!(create(:user, roles: [:moderator]))
    thread = create :forum_thread, title: "Help with Bob"
    create(:forum_post, thread:)
    post = create :forum_post, thread:, user: create(:user, roles: [:staff]), content_markdown: "Rude reply"
    Moderation::ReportContent.(post, create(:user, roles: [:staff]), nil)

    get moderation_review_posts_path

    listed = inertia.props[:posts].sole
    assert_equal ["Forum post", "Forum post in “Help with Bob”", "Rude reply"], listed.values_at(:label, :context, :content)
    assert_equal "https://test.exercism.org/forum/t/#{thread.slug}/#{thread.id}/2", listed[:links][:context]
  end

  private
  def posts_to_check_count
    inertia.props[:adminNav][:groups].flat_map { |group| group[:items] }.find { |item| item[:title] == "Posts to check" }[:count]
  end
end

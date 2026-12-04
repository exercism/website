require "test_helper"

class SerializeAdminNavTest < ActiveSupport::TestCase
  test "gives a moderator the moderator group, with the current page selected and the counts to do" do
    create :user, :system
    moderator = create :user, roles: [:moderator]
    create :user, moderation_status: :purgatory
    comment = create :solution_comment, author: maturing_user
    Moderation::Flag.(comment.content_markdown, comment.author, jev_flagged, record: comment)

    nav = SerializeAdminNav.(moderator, "moderation/review_posts")

    assert_equal(
      { title: "Overview", icon: "dashboard", url: "/admin", is_selected: false },
      nav[:overview]
    )
    assert_equal ["Moderation"], nav[:groups].pluck(:title)
    expected = [
      { title: "Users to check", icon: "lock", url: "/moderation/review/users", is_selected: false, is_external: false, count: 1 },
      { title: "Posts to check", icon: "comment", url: "/moderation/review/posts", is_selected: true, is_external: false, count: 1 },
      { title: "Naughty Users", icon: "user-group", url: "/moderation/users", is_selected: false, is_external: false, count: 0 },
      { title: "Blocked domains", icon: "warning", url: "/moderation/blocked_domains", is_selected: false, is_external: false,
        count: 0 }
    ]
    assert_equal expected, nav[:groups].first[:items]
  end

  test "gives an admin every group, and marks Sidekiq as external" do
    nav = SerializeAdminNav.(create(:user, :admin), "admin/dashboard")

    assert nav[:overview][:is_selected]
    assert_equal ["Admin", "Moderation", "Maintainer admin", "Maintenance"], nav[:groups].pluck(:title)
    sidekiq = nav[:groups].first[:items].find { |item| item[:title] == "Sidekiq" }
    assert sidekiq[:is_external]
  end
end

require "test_helper"

class ViewComponents::Admin::NavTest < ActionView::TestCase
  test "maintainers see only the maintainer group" do
    sign_in!(create(:user, :maintainer))

    html = render(ViewComponents::Admin::Nav.new("admin/site_updates"))

    assert_includes html, "Site updates"
    refute_includes html, "Community videos"
    refute_includes html, "Partners"
  end

  test "maintainer admins see the maintainer admin and maintainer groups" do
    sign_in!(create(:user, :maintainer_admin))

    html = render(ViewComponents::Admin::Nav.new("admin/site_updates"))

    assert_includes html, "Site updates"
    assert_includes html, "Community videos"
    refute_includes html, "Partners"
  end

  test "admins see every group" do
    sign_in!(create(:user, :admin))

    html = render(ViewComponents::Admin::Nav.new("admin/site_updates"))

    assert_includes html, "Site updates"
    assert_includes html, "Community videos"
    assert_includes html, "Partners"
  end

  test "moderators see only the moderator group" do
    sign_in!(create(:user, roles: [:moderator]))

    html = render(ViewComponents::Admin::Nav.new("moderation/users"))

    assert_includes html, "Moderation"
    assert_includes html, "Users to check"
    assert_includes html, "Posts to check"
    assert_includes html, "Naughty Users"
    assert_includes html, "Blocked domains"
    refute_includes html, "Site updates"
    refute_includes html, "Partners"
  end

  test "marks the current page" do
    sign_in!(create(:user, :admin))

    html = render(ViewComponents::Admin::Nav.new("admin/adverts"))

    assert_match %r{<a class="selected" aria-current="page"[^>]*href="/admin/partners"}, html
  end

  test "renders nothing for users below maintainer" do
    sign_in!(create(:user, :staff))

    assert_nil render(ViewComponents::Admin::Nav.new("admin/dashboard")).presence
  end

  test "shows red counts of users and posts to check" do
    create :user, :system
    sign_in!(create(:user, roles: [:moderator]))
    create :user, moderation_status: :purgatory
    flagged = create :user, roles: []
    Moderation::FlagUser.(flagged, jev_flagged, text: "Spam")
    comment = create :solution_comment, author: create(:user, roles: [])
    Moderation::Flag.(comment.content_markdown, comment.author, jev_flagged, record: comment)

    html = Nokogiri::HTML.fragment(render(ViewComponents::Admin::Nav.new("moderation/review_users")))

    # The purgatory user, the flagged user and the author of the flagged post.
    assert_equal "3", html.at_css("a[href='/moderation/review/users'] .count").text
    assert_equal "1", html.at_css("a[href='/moderation/review/posts'] .count").text
    assert_nil html.at_css("a[href='/moderation/users'] .count")
  end

  test "shows no badge when there is nothing to check" do
    sign_in!(create(:user, roles: [:moderator]))

    html = Nokogiri::HTML.fragment(render(ViewComponents::Admin::Nav.new("moderation/review_users")))

    assert_nil html.at_css(".count")
  end
end

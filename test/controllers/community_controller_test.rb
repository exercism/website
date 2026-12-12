require "test_helper"

class CommunityControllerTest < ActionDispatch::IntegrationTest
  test "renders for signed-out users" do
    get community_path

    assert_response :ok
  end

  test "renders for signed-in users" do
    sign_in!(create(:user))

    get community_path

    assert_response :ok
  end

  test "lists the two latest public forum threads, by their most recent post" do
    poster = create :user, handle: "poster"
    latest = create :forum_thread, title: "The latest thread", last_posted_at: 1.hour.ago, last_post_user: poster
    recent = create :forum_thread, title: "A recent thread", last_posted_at: 2.hours.ago
    create :forum_thread, title: "An older but popular thread", last_posted_at: 3.days.ago, likes_count: 9
    create :forum_thread, title: "A moderators' thread", last_posted_at: 1.minute.ago,
      category: Forum::Category.find(:building_moderators)
    create(:forum_thread, title: "A hidden thread", last_posted_at: 1.minute.ago).update_column(:visible, false)

    get community_path

    assert_response :ok
    assert_select "a[href='#{forum_thread_url(latest.slug, latest)}']", text: /The latest thread/
    assert_select "a[href='#{forum_thread_url(recent.slug, recent)}']", text: /A recent thread/
    assert_select "a", text: /Latest post by poster/
    assert_select "a", text: /An older but popular thread/, count: 0
    assert_select "a", text: /A moderators' thread/, count: 0
    assert_select "a", text: /A hidden thread/, count: 0
  end
end

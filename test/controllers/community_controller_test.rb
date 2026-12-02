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

  test "lists the top public forum threads" do
    poster = create :user, handle: "poster"
    top = create :forum_thread, title: "The most liked thread", likes_count: 5
    create :forum_thread, title: "A staff thread", likes_count: 9, category: create(:forum_category, :staff_only)
    create :forum_thread, title: "A deleted thread", likes_count: 9, deleted_at: Time.current
    top.update!(last_post_user: poster)

    get community_path

    assert_response :ok
    assert_select "a[href='#{forum_thread_path(top.slug, top)}']", text: /The most liked thread/
    assert_select "a", text: /Latest post by poster/
    assert_select "a", text: /A staff thread/, count: 0
    assert_select "a", text: /A deleted thread/, count: 0
  end
end

require "test_helper"

class Forum::PostsControllerTest < ActionDispatch::IntegrationTest
  test "new has the thread, the post being replied to and the draft" do
    sign_in!
    thread = create :forum_thread
    reply_to = create(:forum_post, thread:)
    create :forum_draft, user: @current_user, key: "reply-#{thread.id}", content_markdown: "Half a reply"

    get forum_new_thread_reply_path(thread.slug, thread, to: 1)

    assert_response :ok
    assert_inertia_component "Forum/Posts/New"
    assert_inertia_props(replyTo: { id: reply_to.id, number: 1, handle: reply_to.user.handle })
    assert_equal thread.id, inertia.props[:thread][:id]
    assert_equal "Half a reply", inertia.props[:draft][:contentMarkdown]
  end

  test "new needs a signed-in user" do
    thread = create :forum_thread

    get forum_new_thread_reply_path(thread.slug, thread)

    assert_redirected_to new_user_session_path
  end

  test "new 404s for a thread in the moderators' category" do
    sign_in!
    thread = create :forum_thread, category: Forum::Category.find(:building_moderators)

    get forum_new_thread_reply_path(thread.slug, thread)

    assert_response :not_found
  end

  test "new sends a student back to a locked thread" do
    sign_in!
    thread = create :forum_thread, locked_at: Time.current

    get forum_new_thread_reply_path(thread.slug, thread)

    assert_redirected_to forum_thread_path(thread.slug, thread)
  end

  test "new lets a moderator reply to a locked thread" do
    sign_in! create(:user, roles: [:moderator])
    thread = create :forum_thread, locked_at: Time.current

    get forum_new_thread_reply_path(thread.slug, thread)

    assert_response :ok
    assert_inertia_component "Forum/Posts/New"
  end
end

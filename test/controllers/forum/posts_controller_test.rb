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
    assert_inertia_props(reply_to: { id: reply_to.id, number: 1, handle: reply_to.user.handle })
    assert_equal thread.id, inertia.props[:thread][:id]
    assert_equal "Half a reply", inertia.props[:draft][:content_markdown]
  end

  test "new needs a signed-in user" do
    thread = create :forum_thread

    get forum_new_thread_reply_path(thread.slug, thread)

    assert_redirected_to new_user_session_path
  end

  test "new 404s for a staff-only thread" do
    sign_in!
    thread = create :forum_thread, category: create(:forum_category, :staff_only)

    get forum_new_thread_reply_path(thread.slug, thread)

    assert_response :not_found
  end

  test "create adds a reply and shows it" do
    sign_in!
    thread = create :forum_thread
    first = create(:forum_post, thread:)

    post forum_thread_posts_path(thread), params: { content_markdown: "A reply", reply_to_post_id: first.id }

    assert_redirected_to forum_thread_post_path(thread.slug, thread, 2)
    assert_equal first, Forum::Post.last.reply_to_post
  end

  test "create sends the user back if the thread is closed" do
    sign_in!
    thread = create :forum_thread, closed_at: Time.current

    post forum_thread_posts_path(thread), params: { content_markdown: "A reply" },
      headers: { "Referer" => forum_thread_url(thread.slug, thread) }

    assert_redirected_to forum_thread_path(thread.slug, thread)
    assert_equal I18n.t("forum.errors.thread_closed"), inertia_errors[:base]
    assert_equal 0, thread.posts.count
  end

  test "create sends the user back if the reply is to a post in another thread" do
    sign_in!
    thread = create :forum_thread

    post forum_thread_posts_path(thread), params: { content_markdown: "A reply", reply_to_post_id: create(:forum_post).id }

    assert_equal I18n.t("forum.errors.post_not_in_thread"), inertia_errors[:base]
    assert_equal 0, thread.posts.count
  end

  test "create sends a user who hasn't onboarded to onboarding, and back to the thread" do
    sign_in! create(:user, :not_onboarded)
    thread = create :forum_thread

    post forum_thread_posts_path(thread), params: { content_markdown: "Hello there" },
      headers: { "X-Inertia" => "true", "Referer" => forum_thread_url(thread.slug, thread) }

    assert_response :conflict
    assert_equal user_onboarding_path, response.headers["X-Inertia-Location"]
    assert_equal forum_thread_path(thread.slug, thread), session["user_return_to"]
    assert_equal 0, thread.posts.count
  end

  test "create is limited to 20 posts in 10 minutes, and 5 in a minute" do
    sign_in!
    thread = create :forum_thread

    { forum_posts: 20, forum_posts_burst: 5 }.each do |name, max|
      Rails.cache.clear
      Rails.cache.write("rate-limit:#{name}:#{@current_user.id}", max)

      post forum_thread_posts_path(thread), params: { content_markdown: "A reply" },
        headers: { "X-Inertia" => "true" }

      assert_equal I18n.t("forum.errors.rate_limited"), inertia_errors[:base]
    end
    assert_equal 0, thread.posts.count
  end

  test "create 404s for a staff-only thread" do
    sign_in!
    thread = create :forum_thread, category: create(:forum_category, :staff_only)

    post forum_thread_posts_path(thread), params: { content_markdown: "A reply" }

    assert_response :not_found
  end

  test "the author can edit a post" do
    sign_in!
    forum_post = create :forum_post, user: @current_user, content_markdown: "Old"
    thread = forum_post.thread

    patch forum_post_path(forum_post), params: { content_markdown: "New" },
      headers: { "Referer" => forum_thread_url(thread.slug, thread) }

    assert_redirected_to forum_thread_path(thread.slug, thread)
    assert_equal "New", forum_post.reload.content_markdown
    assert_equal 1, forum_post.revisions_count
  end

  test "other users can't edit a post" do
    sign_in!
    forum_post = create :forum_post, content_markdown: "Old"

    patch forum_post_path(forum_post), params: { content_markdown: "New" }

    assert_equal I18n.t("forum.errors.post_not_editable"), inertia_errors[:base]
    assert_equal "Old", forum_post.reload.content_markdown
  end

  test "an author can't edit a post in a closed thread" do
    sign_in!
    forum_post = create :forum_post, user: @current_user, content_markdown: "Old",
      thread: create(:forum_thread, closed_at: Time.current)

    patch forum_post_path(forum_post), params: { content_markdown: "New" }

    assert_equal "Old", forum_post.reload.content_markdown
  end

  test "create 404s for a deleted thread, even to its author" do
    sign_in!
    thread = create :forum_thread, user: @current_user, deleted_at: Time.current

    post forum_thread_posts_path(thread), params: { content_markdown: "A reply" }

    assert_response :not_found
  end

  test "create sends staff back if the thread is deleted" do
    sign_in! create(:user, roles: [:maintainer_admin])
    thread = create :forum_thread, deleted_at: Time.current

    post forum_thread_posts_path(thread), params: { content_markdown: "A reply" }

    assert_equal I18n.t("forum.errors.thread_deleted"), inertia_errors[:base]
    assert_equal 0, thread.posts.count
  end

  test "create sends the user back if the reply is to a deleted post" do
    sign_in!
    thread = create :forum_thread
    create(:forum_post, thread:)
    deleted = create(:forum_post, thread:, deleted_at: Time.current)

    post forum_thread_posts_path(thread), params: { content_markdown: "A reply", reply_to_post_id: deleted.id }

    assert_equal I18n.t("forum.errors.post_deleted"), inertia_errors[:base]
    assert_equal 2, thread.posts.count
  end

  test "the author can delete a reply" do
    sign_in!
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create :forum_post, thread:, user: @current_user

    delete forum_post_path(reply), headers: { "Referer" => forum_thread_url(thread.slug, thread) }

    assert_redirected_to forum_thread_path(thread.slug, thread)
    assert reply.reload.deleted?
    refute thread.reload.deleted?
  end

  test "the author can delete a reply in a closed thread" do
    sign_in!
    thread = create :forum_thread, closed_at: Time.current
    create(:forum_post, thread:)
    reply = create :forum_post, thread:, user: @current_user

    delete forum_post_path(reply)

    assert reply.reload.deleted?
  end

  test "deleting the opening post deletes the thread, and goes to its category" do
    sign_in!
    thread = create :forum_thread, user: @current_user
    first = create :forum_post, thread:, user: @current_user

    delete forum_post_path(first)

    assert_redirected_to forum_category_path(thread.category.slug)
    assert thread.reload.deleted?
  end

  test "the opening post can't be deleted once someone else has replied" do
    sign_in!
    thread = create :forum_thread, user: @current_user
    first = create :forum_post, thread:, user: @current_user
    create(:forum_post, thread:)

    delete forum_post_path(first)

    assert_equal I18n.t("forum.errors.thread_has_replies"), inertia_errors[:base]
    refute thread.reload.deleted?
  end

  test "other users can't delete a post" do
    sign_in! create(:user, roles: [:maintainer_admin])
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:)

    delete forum_post_path(reply)

    assert_equal I18n.t("forum.errors.post_not_deletable"), inertia_errors[:base]
    refute reply.reload.deleted?
  end

  test "a deleted post is a 404, even to its author" do
    sign_in!
    forum_post = create :forum_post, user: @current_user, content_markdown: "Old", deleted_at: Time.current

    patch forum_post_path(forum_post), params: { content_markdown: "New" }

    assert_response :not_found
    assert_equal "Old", forum_post.reload.content_markdown
  end

  private
  def inertia_errors = session[:inertia_errors].with_indifferent_access
end

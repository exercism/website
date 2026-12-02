require "test_helper"

class Forum::ThreadsControllerTest < ActionDispatch::IntegrationTest
  test "shows a thread and a page of its posts" do
    parent = create :forum_category
    thread = create :forum_thread, title: "Hello forum", category: create(:forum_category, parent:)
    create(:forum_post, thread:)

    get forum_thread_path(thread.slug, thread)

    assert_response :ok
    assert_inertia_component "Forum/Threads/Show"
    assert_inertia_props(viewer_state: nil, post_number: nil)
    assert_equal "Hello forum", inertia.props[:thread][:title]
    assert_equal parent.id, inertia.props[:parent_category][:id]
    assert_equal([1], inertia.props[:posts][:results].map { |p| p[:number] })
    assert_equal({ "current_page" => 1, "total_count" => 1, "total_pages" => 1 }, inertia.props[:posts][:meta])
    assert_no_inertia_prop :reply_draft
  end

  test "a post's URL shows the page that holds it" do
    thread = create :forum_thread
    22.times { create :forum_post, thread: }

    get forum_thread_post_path(thread.slug, thread, 22)

    assert_inertia_props(post_number: 22)
    assert_equal([21, 22], inertia.props[:posts][:results].map { |p| p[:number] })
  end

  test "has what the signed-in user can do" do
    sign_in!
    thread = create :forum_thread, user: @current_user
    first = create :forum_post, thread:, user: @current_user
    theirs = create(:forum_post, thread:)
    reply = create :forum_post, thread:, user: @current_user
    Forum::Post::Like.(theirs, @current_user)

    get forum_thread_path(thread.slug, thread)

    assert_inertia_props(
      viewer_state: {
        liked_post_ids: [theirs.id], editable_post_ids: [first.id, reply.id], deletable_post_ids: [reply.id],
        can_mark_solution: true
      }
    )
  end

  test "a deleted reply is a placeholder for everyone but staff, its author included" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    deleted = create :forum_post, thread:, content_markdown: "Secret", deleted_at: Time.current

    [nil, deleted.user].each do |user|
      sign_in!(user) if user
      get forum_thread_path(thread.slug, thread)

      placeholder = inertia.props[:posts][:results].second
      assert_equal [2, true, nil, ""], placeholder.values_at(:number, :is_deleted, :author, :content_markdown)
    end

    sign_in! create(:user, roles: [:maintainer_admin])
    get forum_thread_path(thread.slug, thread)
    assert_equal "Secret", inertia.props[:posts][:results].second[:content_markdown]
  end

  test "a deleted thread is a 404 for everyone but staff, its author included" do
    thread = create :forum_thread, deleted_at: Time.current
    create(:forum_post, thread:, user: thread.user)

    get forum_thread_path(thread.slug, thread)
    assert_response :not_found

    sign_in! thread.user
    get forum_thread_path(thread.slug, thread)
    assert_response :not_found

    sign_in! create(:user, roles: [:maintainer_admin])
    get forum_thread_path(thread.slug, thread)
    assert_response :ok
    assert inertia.props[:thread][:is_deleted]
  end

  test "loads the reply's draft when the dock asks for it" do
    sign_in!
    thread = create :forum_thread
    create :forum_draft, user: @current_user, key: "reply-#{thread.id}", content_markdown: "Half a reply"

    get forum_thread_path(thread.slug, thread)
    inertia_reload_only :reply_draft

    assert_equal "Half a reply", inertia.props[:reply_draft][:content_markdown]
  end

  test "redirects a wrong slug permanently" do
    thread = create :forum_thread

    get forum_thread_path("wrong", thread)
    assert_response :moved_permanently
    assert_redirected_to forum_thread_path(thread.slug, thread)

    get forum_thread_post_path("wrong", thread, 3)
    assert_redirected_to forum_thread_post_path(thread.slug, thread, 3)
  end

  test "a staff-only thread is a 404 for everyone but staff" do
    thread = create :forum_thread, category: create(:forum_category, :staff_only)

    get forum_thread_path(thread.slug, thread)
    assert_response :not_found

    # The wrong slug gives nothing away either.
    get forum_thread_path("wrong", thread)
    assert_response :not_found
  end

  test "staff can see a staff-only thread" do
    thread = create :forum_thread, category: create(:forum_category, :staff_only)
    sign_in! create(:user, roles: [:maintainer_admin])

    get forum_thread_path(thread.slug, thread)

    assert_response :ok
    refute_includes response.headers["Cache-Control"].to_s, "public"
  end

  test "an Inertia visit to a missing thread loads the 404 page in full" do
    get forum_thread_path("gone", 1), headers: { "X-Inertia" => "true" }

    assert_response :conflict
    assert_equal "/forum/t/gone/1", response.headers["X-Inertia-Location"]
  end

  test "new has what the composer needs" do
    category = create :forum_category
    sign_in!
    create :forum_draft, user: @current_user, title: "Half a title"

    get forum_new_thread_path(category: category.id)

    assert_response :ok
    assert_inertia_component "Forum/Threads/New"
    assert_inertia_props(initial_category_id: category.id, tag_suggestions: [])
    assert_equal([category.id], inertia.props[:categories].map { |c| c[:id] })
    assert_equal "Half a title", inertia.props[:draft][:title]
  end

  test "new needs a signed-in user, and comes back" do
    get forum_new_thread_path

    assert_redirected_to new_user_session_path
    assert_equal "/forum/new", session["user_return_to"]
  end

  test "new needs an onboarded user, and comes back" do
    sign_in! create(:user, :not_onboarded)

    get forum_new_thread_path

    assert_redirected_to user_onboarding_path
    assert_equal "/forum/new", session["user_return_to"]
  end

  test "create makes a thread and shows it" do
    sign_in!
    category = create :forum_category

    post forum_threads_path, params: {
      category_id: category.id, title: "My new thread", content_markdown: "Hello", tag_names: ["ruby"]
    }

    thread = Forum::Thread.last
    assert_redirected_to forum_thread_path(thread.slug, thread)
    assert_equal @current_user, thread.user
    assert_equal ["ruby"], thread.tags.map(&:name)
    assert_equal "<p>Hello</p>\n", thread.first_post.content_html
  end

  test "create sends validation errors back" do
    sign_in!

    post forum_threads_path, params: { category_id: create(:forum_category).id, title: "Hi", content_markdown: "x" }

    assert_redirected_to forum_root_path
    assert_includes inertia_errors[:title], "too short"
    assert_equal 0, Forum::Thread.count
  end

  test "create will not post into a staff-only category for non-staff" do
    sign_in!

    post forum_threads_path, params: {
      category_id: create(:forum_category, :staff_only).id, title: "Sneaky thread", content_markdown: "x"
    }

    assert_redirected_to forum_root_path
    assert_equal 0, Forum::Thread.count
  end

  test "create is limited to 5 threads in 10 minutes" do
    sign_in!
    Rails.cache.write("rate-limit:forum_threads:#{@current_user.id}", 5)

    post forum_threads_path, params: {
      category_id: create(:forum_category).id, title: "One too many", content_markdown: "x"
    }, headers: { "X-Inertia" => "true" }

    assert_redirected_to forum_root_path
    assert_equal 0, Forum::Thread.count
  end

  test "create needs a signed-in user" do
    post forum_threads_path, params: { title: "My new thread" }, headers: { "X-Inertia" => "true" }

    assert_response :conflict
    assert_equal 0, Forum::Thread.count
  end

  test "the author can delete their thread" do
    sign_in!
    thread = create :forum_thread, user: @current_user
    create(:forum_post, thread:, user: @current_user)

    delete forum_destroy_thread_path(thread), headers: { "X-Inertia" => "true" }

    assert_redirected_to forum_category_path(thread.category.slug)
    assert thread.reload.deleted?
  end

  test "the author can't delete a thread once someone else has replied" do
    sign_in!
    thread = create :forum_thread, user: @current_user
    create(:forum_post, thread:, user: @current_user)
    create(:forum_post, thread:)

    delete forum_destroy_thread_path(thread), headers: { "X-Inertia" => "true" }

    assert_equal I18n.t("forum.errors.thread_has_replies"), inertia_errors[:base]
    refute thread.reload.deleted?
  end

  test "other users can't delete a thread" do
    sign_in!
    thread = create :forum_thread
    create(:forum_post, thread:, user: thread.user)

    delete forum_destroy_thread_path(thread), headers: { "X-Inertia" => "true" }

    assert_equal I18n.t("forum.errors.thread_not_deletable"), inertia_errors[:base]
    refute thread.reload.deleted?
  end

  test "delete needs a signed-in user" do
    thread = create :forum_thread

    delete forum_destroy_thread_path(thread), headers: { "X-Inertia" => "true" }

    assert_response :conflict
    refute thread.reload.deleted?
  end

  test "delete is limited to 10 a minute" do
    sign_in!
    thread = create :forum_thread, user: @current_user
    Rails.cache.write("rate-limit:forum_deletes:#{@current_user.id}", 10)

    delete forum_destroy_thread_path(thread), headers: { "X-Inertia" => "true" }

    assert_equal I18n.t("forum.errors.rate_limited"), inertia_errors[:base]
    refute thread.reload.deleted?
  end

  private
  def inertia_errors = session[:inertia_errors].with_indifferent_access
end

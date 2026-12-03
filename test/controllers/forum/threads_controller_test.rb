require "test_helper"

class Forum::ThreadsControllerTest < ActionDispatch::IntegrationTest
  test "shows a thread and a page of its posts" do
    parent = create :forum_category
    thread = create :forum_thread, title: "Hello forum", category: create(:forum_category, parent:)
    create(:forum_post, thread:)

    get forum_thread_path(thread.slug, thread)

    assert_response :ok
    assert_inertia_component "Forum/Threads/Show"
    assert_inertia_props(viewerState: nil, postNumber: nil)
    assert_equal "Hello forum", inertia.props[:thread][:title]
    assert_equal parent.id, inertia.props[:parentCategory][:id]
    assert_equal([1], inertia.props[:posts][:results].map { |p| p[:number] })
    assert_equal(
      { "currentPage" => 1, "totalCount" => 1, "totalPages" => 1, "perPage" => Forum::Post::PER_PAGE },
      inertia.props[:posts][:meta]
    )
    assert_no_inertia_prop :replyDraft
  end

  test "a post's URL shows the page that holds it" do
    thread = create :forum_thread
    22.times { create :forum_post, thread: }

    get forum_thread_post_path(thread.slug, thread, 22)

    assert_inertia_props(postNumber: 22)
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
      viewerState: {
        likedPostIds: [theirs.id], editablePostIds: [first.id, reply.id], deletablePostIds: [reply.id],
        canMarkResolution: true,
        canReply: true
      }
    )
  end

  test "a deleted reply is a placeholder for everyone but moderators, its author included" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    deleted = create :forum_post, thread:, content_markdown: "Secret", deleted_at: Time.current

    [nil, deleted.user].each do |user|
      sign_in!(user) if user
      get forum_thread_path(thread.slug, thread)

      placeholder = inertia.props[:posts][:results].second
      assert_equal [2, true, nil, ""], placeholder.values_at(:number, :isDeleted, :author, :contentMarkdown)
    end

    sign_in! create(:user, roles: [:moderator])
    get forum_thread_path(thread.slug, thread)
    assert_equal "Secret", inertia.props[:posts][:results].second[:contentMarkdown]
  end

  test "a deleted thread is a 404 for everyone but moderators, its author included" do
    thread = create :forum_thread, deleted_at: Time.current
    create(:forum_post, thread:, user: thread.user)

    get forum_thread_path(thread.slug, thread)
    assert_response :not_found

    sign_in! thread.user
    get forum_thread_path(thread.slug, thread)
    assert_response :not_found

    sign_in! create(:user, roles: [:moderator])
    get forum_thread_path(thread.slug, thread)
    assert_response :ok
    assert inertia.props[:thread][:isDeleted]
  end

  test "loads the reply's draft when the dock asks for it" do
    sign_in!
    thread = create :forum_thread
    create :forum_draft, user: @current_user, key: "reply-#{thread.id}", content_markdown: "Half a reply"

    get forum_thread_path(thread.slug, thread)
    inertia_reload_only :reply_draft

    assert_equal "Half a reply", inertia.props[:replyDraft][:contentMarkdown]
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
    sign_in! create(:user, roles: [:moderator])

    get forum_thread_path(thread.slug, thread)

    assert_response :ok
    refute_includes response.headers["Cache-Control"].to_s, "public"
  end

  test "new has what the composer needs" do
    category = create :forum_category
    sign_in!
    create :forum_draft, user: @current_user, title: "Half a title"

    get forum_new_thread_path(category: category.id)

    assert_response :ok
    assert_inertia_component "Forum/Threads/New"
    assert_inertia_props(initialCategoryId: category.id, tagSuggestions: [])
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
end

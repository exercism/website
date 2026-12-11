require_relative "../base_test_case"

class API::Forum::PostsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_post_path, args: 1, method: :patch
  guard_incorrect_token! :api_forum_post_path, args: 1, method: :delete

  test "the author can edit a post" do
    setup_user
    forum_post = create :forum_post, user: @current_user, content_markdown: "Old"

    patch api_forum_post_path(forum_post), params: { content_markdown: "New" }, headers: @headers, as: :json

    assert_response :ok
    assert_equal "New", forum_post.reload.content_markdown
    assert_equal 1, forum_post.revisions_count
    assert_equal "<p>New</p>\n", response.parsed_body.dig("post", "content_html")
    assert_equal 1, response.parsed_body.dig("post", "revisions_count")
    assert response.parsed_body.dig("post", "edited_at")
    assert_equal forum_post.thread_id, response.parsed_body.dig("thread", "id")
  end

  test "a moderator can edit someone else's post in a locked thread, and the revision records them" do
    setup_user create(:user, roles: [:moderator])
    forum_post = create :forum_post, content_markdown: "Old", thread: create(:forum_thread, locked_at: Time.current)

    patch api_forum_post_path(forum_post), params: { content_markdown: "New" }, headers: @headers, as: :json

    assert_response :ok
    assert_equal "New", forum_post.reload.content_markdown
    assert_equal @current_user, forum_post.revisions.last.user
  end

  test "other users can't edit a post" do
    setup_user
    forum_post = create :forum_post, content_markdown: "Old"

    patch api_forum_post_path(forum_post), params: { content_markdown: "New" }, headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_post_not_editable", response.parsed_body.dig("error", "type")
    assert_equal "Old", forum_post.reload.content_markdown
  end

  test "an author can't edit a post in a locked thread" do
    setup_user
    forum_post = create :forum_post, user: @current_user, content_markdown: "Old",
      thread: create(:forum_thread, locked_at: Time.current)

    patch api_forum_post_path(forum_post), params: { content_markdown: "New" }, headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "Old", forum_post.reload.content_markdown
  end

  test "edit sends validation errors" do
    setup_user
    forum_post = create :forum_post, user: @current_user, content_markdown: "Old"

    patch api_forum_post_path(forum_post), params: { content_markdown: "" }, headers: @headers, as: :json

    assert_response :bad_request
    assert response.parsed_body.dig("error", "errors", "content_markdown").present?
    assert_equal "Old", forum_post.reload.content_markdown
  end

  test "a deleted post is a 404 to edit, even for its author" do
    setup_user
    forum_post = create :forum_post, number: 1, user: @current_user, content_markdown: "Old", deleted_at: Time.current

    patch api_forum_post_path(forum_post), params: { content_markdown: "New" }, headers: @headers, as: :json

    assert_response :not_found
    assert_equal "Old", forum_post.reload.content_markdown
  end

  test "edit is limited to 5 a minute" do
    setup_user
    forum_post = create :forum_post, user: @current_user, content_markdown: "Old"
    Rails.cache.write("rate-limit:forum_edits:#{@current_user.id}", 5)

    patch api_forum_post_path(forum_post), params: { content_markdown: "New" }, headers: @headers, as: :json

    assert_response :too_many_requests
    assert_equal "Old", forum_post.reload.content_markdown
  end

  test "edit has no limit for moderators" do
    setup_user create(:user, roles: [:moderator])
    forum_post = create :forum_post, content_markdown: "Old"
    Rails.cache.write("rate-limit:forum_edits:#{@current_user.id}", 5)

    patch api_forum_post_path(forum_post), params: { content_markdown: "New" }, headers: @headers, as: :json

    assert_response :ok
    assert_equal "New", forum_post.reload.content_markdown
  end

  test "the author can delete a reply, which is removed, and gets the thread" do
    setup_user
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create :forum_post, thread:, user: @current_user

    delete api_forum_post_path(reply), headers: @headers, as: :json

    assert_response :ok
    refute Forum::Post.exists?(reply.id)
    assert_nil response.parsed_body["post"]
    refute response.parsed_body["is_thread_deleted"]
    assert_equal 1, response.parsed_body.dig("thread", "posts_count")
  end

  test "deleting the resolution takes it off the thread" do
    setup_user
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create :forum_post, thread:, user: @current_user
    thread.update!(resolution_post: reply)

    delete api_forum_post_path(reply), headers: @headers, as: :json

    assert_response :ok
    refute response.parsed_body.dig("thread", "is_resolved")
    assert_nil response.parsed_body.dig("thread", "resolution_post")
  end

  test "the author can delete a reply in a locked thread" do
    setup_user
    thread = create :forum_thread, locked_at: Time.current
    create(:forum_post, thread:)
    reply = create :forum_post, thread:, user: @current_user

    delete api_forum_post_path(reply), headers: @headers, as: :json

    assert_response :ok
    refute Forum::Post.exists?(reply.id)
  end

  test "deleting the opening post of a thread with no replies deletes the thread" do
    setup_user
    thread = create :forum_thread, user: @current_user
    first = create :forum_post, thread:, user: @current_user

    delete api_forum_post_path(first), headers: @headers, as: :json

    assert_response :ok
    refute Forum::Thread.exists?(thread.id)
    assert response.parsed_body["is_thread_deleted"]
    assert_nil response.parsed_body["post"]
    assert_equal thread.category.path_slug, response.parsed_body.dig("thread", "category", "path")
  end

  test "an author deleting the opening post after a reply keeps the thread and gets the placeholder" do
    setup_user
    thread = create :forum_thread, user: @current_user
    first = create :forum_post, thread:, user: @current_user, content_markdown: "My question"
    create(:forum_post, thread:)

    delete api_forum_post_path(first), headers: @headers, as: :json

    assert_response :ok
    assert Forum::Thread.exists?(thread.id)
    assert first.reload.deleted?
    refute response.parsed_body["is_thread_deleted"]
    assert_equal({ "number" => 1, "is_deleted" => true, "author" => nil, "content_markdown" => "" },
      response.parsed_body["post"].slice("number", "is_deleted", "author", "content_markdown"))
  end

  test "a moderator deleting someone's opening post after someone else replied keeps the thread" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user)
    create(:forum_post, thread:)

    delete api_forum_post_path(first), headers: @headers, as: :json

    assert_response :ok
    assert Forum::Thread.exists?(thread.id)
    assert first.reload.deleted?
    refute response.parsed_body["is_thread_deleted"]
  end

  test "a moderator deleting someone's opening post with no other replies deletes the thread" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread
    first = create(:forum_post, thread:, user: thread.user)

    delete api_forum_post_path(first), headers: @headers, as: :json

    assert_response :ok
    refute Forum::Thread.exists?(thread.id)
    assert response.parsed_body["is_thread_deleted"]
  end

  test "a moderator can delete a reply waiting for Jev" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread
    create(:forum_post, thread:, user: thread.user)
    reply = create(:forum_post, thread:, moderation_status: :unchecked_presume_unsafe)

    delete api_forum_post_path(reply), headers: @headers, as: :json

    assert_response :ok
    refute Forum::Post.exists?(reply.id)
    assert Forum::Thread.exists?(thread.id)
  end

  test "moderators can delete someone else's reply" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:)

    delete api_forum_post_path(reply), headers: @headers, as: :json

    assert_response :ok
    refute Forum::Post.exists?(reply.id)
  end

  test "other users can't delete a post" do
    setup_user
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:)

    delete api_forum_post_path(reply), headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_post_not_deletable", response.parsed_body.dig("error", "type")
    assert Forum::Post.exists?(reply.id)
  end

  test "a deleted opening post is a 404 to delete again, even for its author" do
    setup_user
    thread = create :forum_thread, user: @current_user
    first = create :forum_post, thread:, user: @current_user, number: 1, deleted_at: Time.current
    create(:forum_post, thread:)

    delete api_forum_post_path(first), headers: @headers, as: :json

    assert_response :not_found
  end

  test "delete is limited to 10 a minute" do
    setup_user
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create :forum_post, thread:, user: @current_user
    Rails.cache.write("rate-limit:forum_deletes:#{@current_user.id}", 10)

    delete api_forum_post_path(reply), headers: @headers, as: :json

    assert_response :too_many_requests
    assert Forum::Post.exists?(reply.id)
  end

  guard_incorrect_token! :api_forum_posts_path

  test "the feed with since=latest gives no posts and the newest post the user's feed would return" do
    setup_user
    seen = create :forum_post
    create :forum_post, thread: create(:forum_thread, category: Forum::Category.find(:building_moderators))
    travel 2.minutes
    settling = create :forum_post

    get api_forum_posts_path(since: "latest"), headers: @headers, as: :json

    assert_response :ok
    assert_equal({ "posts" => [], "meta" => { "next_since" => seen.id, "has_more" => false } }, response.parsed_body)

    travel 2.minutes
    get api_forum_posts_path(since: seen.id), headers: @headers, as: :json
    assert_equal [settling.id], response.parsed_body["posts"].pluck("id")
  end

  test "the feed with since=latest gives 0 when there are no posts" do
    setup_user

    get api_forum_posts_path(since: "latest"), headers: @headers, as: :json

    assert_equal({ "next_since" => 0, "has_more" => false }, response.parsed_body["meta"])
  end

  test "the feed gives posts after the cursor, oldest first, with their threads" do
    setup_user
    category = Forum::Category.find(:support_translation)
    thread = create :forum_thread, category:, locale: "de", user: create(:user, handle: "asker"), title: "A question"
    first = create :forum_post, thread:, user: thread.user, content_markdown: "Hello **there**"
    second = create :forum_post, thread:, reply_to_post: first, user: @current_user
    third = create :forum_post, thread:, user: @current_user
    travel 2.minutes

    get api_forum_posts_path(since: first.id), headers: @headers, as: :json

    assert_response :ok
    assert_equal([second.id, third.id], response.parsed_body["posts"].map { |p| p["id"] })
    assert_equal({ "next_since" => third.id, "has_more" => false }, response.parsed_body["meta"])
    post = response.parsed_body["posts"].first
    assert_equal [2, 1, @current_user.handle], [post["number"], post["reply_to_post_number"], post.dig("author", "handle")]
    assert_equal Forum::SerializePost.(second, @current_user).keys.map(&:to_s).sort, (post.keys - ["thread"]).sort
    assert_equal(
      { "id" => thread.id, "title" => "A question", "title_html" => "A question", "slug" => thread.slug,
        "track_slug" => nil, "track_icon_url" => nil, "exercise_slug" => nil, "exercise_icon_url" => nil,
        "locale" => "de", "is_locked" => false, "is_pinned" => false,
        "url" => Exercism::Routes.forum_thread_url(thread.slug, thread),
        "category" => { "id" => category.id, "slug" => category.slug, "path" => category.path_slug, "name" => category.name,
                        "parent" => { "id" => "support", "slug" => "support", "path" => "support",
                                      "name" => "Bugs, problems and questions" } } },
      post["thread"]
    )
  end

  test "the feed starts at the beginning without a cursor" do
    setup_user
    post = create :forum_post
    travel 2.minutes

    get api_forum_posts_path, headers: @headers, as: :json

    assert_equal([post.id], response.parsed_body["posts"].map { |p| p["id"] })
  end

  test "the feed pages with limit and next_since" do
    setup_user
    posts = Array.new(3) { create :forum_post }
    travel 2.minutes

    get api_forum_posts_path(limit: 2), headers: @headers, as: :json

    assert_equal(posts.first(2).map(&:id), response.parsed_body["posts"].map { |p| p["id"] })
    assert_equal({ "next_since" => posts[1].id, "has_more" => true }, response.parsed_body["meta"])
    travel 2.minutes

    get api_forum_posts_path(limit: 2, since: posts[1].id), headers: @headers, as: :json

    assert_equal([posts.last.id], response.parsed_body["posts"].map { |p| p["id"] })
    assert_equal({ "next_since" => posts.last.id, "has_more" => false }, response.parsed_body["meta"])
  end

  test "the feed is empty and keeps the cursor when there is nothing new" do
    setup_user
    post = create :forum_post
    travel 2.minutes

    get api_forum_posts_path(since: post.id), headers: @headers, as: :json

    assert_equal [], response.parsed_body["posts"]
    assert_equal({ "next_since" => post.id, "has_more" => false }, response.parsed_body["meta"])
  end

  test "edited_since gives only the posts edited after that time, with the same cursor" do
    setup_user
    thread = create :forum_thread
    create :forum_post, thread:, edited_at: Time.utc(2026, 12, 1)
    edited = create :forum_post, thread:, edited_at: Time.utc(2026, 12, 3, 10)
    create(:forum_post, thread:)
    travel 2.minutes

    get api_forum_posts_path(edited_since: "2026-12-02T00:00:00Z"), headers: @headers, as: :json

    assert_equal([edited.id], response.parsed_body["posts"].map { |p| p["id"] })
    assert_equal edited.edited_at.iso8601, response.parsed_body["posts"].first["edited_at"]
  end

  test "edited_since must be an ISO 8601 time" do
    setup_user
    travel 2.minutes

    get api_forum_posts_path(edited_since: "yesterday"), headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "forum_invalid_time", response.parsed_body.dig("error", "type")
    assert_equal "edited_since must be an ISO 8601 time.", response.parsed_body.dig("error", "message")
  end

  test "the feed hides the staff categories from normal users" do
    setup_user
    visible = create :forum_post
    create :forum_post, thread: create(:forum_thread, category: Forum::Category.find(:building_moderators))
    create :forum_post, thread: create(:forum_thread, category: Forum::Category.find(:building_maintainer_admins))
    travel 2.minutes

    get api_forum_posts_path, headers: @headers, as: :json

    assert_equal([visible.id], response.parsed_body["posts"].map { |p| p["id"] })
  end

  test "the feed gives moderators the Moderators category" do
    setup_user create(:user, roles: [:moderator])
    staff = create :forum_post, thread: create(:forum_thread, category: Forum::Category.find(:building_moderators))
    create :forum_post, thread: create(:forum_thread, category: Forum::Category.find(:building_maintainer_admins))
    travel 2.minutes

    get api_forum_posts_path, headers: @headers, as: :json

    assert_equal([staff.id], response.parsed_body["posts"].map { |p| p["id"] })
  end

  test "the feed shows a deleted opening post as a placeholder, to moderators too" do
    thread = create :forum_thread
    deleted = create(:forum_post, thread:, number: 1, deleted_at: Time.current)
    setup_user create(:user, roles: [:moderator])
    travel 2.minutes

    get api_forum_posts_path, headers: @headers, as: :json

    post = response.parsed_body["posts"].find { |p| p["id"] == deleted.id }
    assert_equal ["", true, nil], [post["content_markdown"], post["is_deleted"], post["author"]]
  end

  test "the feed needs no onboarding" do
    setup_user(create(:user, :not_onboarded))
    post = create :forum_post
    travel 2.minutes

    get api_forum_posts_path, headers: @headers, as: :json

    assert_equal([post.id], response.parsed_body["posts"].map { |p| p["id"] })
  end
end

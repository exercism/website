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
    forum_post = create :forum_post, user: @current_user, content_markdown: "Old", deleted_at: Time.current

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

  test "the author can delete a reply, and gets the placeholder and the thread" do
    setup_user
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create :forum_post, thread:, user: @current_user

    delete api_forum_post_path(reply), headers: @headers, as: :json

    assert_response :ok
    assert reply.reload.deleted?
    refute thread.reload.deleted?
    assert_equal({ "number" => 2, "is_deleted" => true, "author" => nil, "content_markdown" => "" },
      response.parsed_body["post"].slice("number", "is_deleted", "author", "content_markdown"))
    assert_equal thread.posts_count, response.parsed_body.dig("thread", "posts_count")
  end

  test "staff get what their own deleted reply said" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create :forum_post, thread:, user: @current_user, content_markdown: "Secret"

    delete api_forum_post_path(reply), headers: @headers, as: :json

    assert_response :ok
    assert_equal "Secret", response.parsed_body.dig("post", "content_markdown")
    assert response.parsed_body.dig("post", "is_deleted")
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
    refute response.parsed_body.dig("post", "is_resolution")
  end

  test "the author can delete a reply in a locked thread" do
    setup_user
    thread = create :forum_thread, locked_at: Time.current
    create(:forum_post, thread:)
    reply = create :forum_post, thread:, user: @current_user

    delete api_forum_post_path(reply), headers: @headers, as: :json

    assert_response :ok
    assert reply.reload.deleted?
  end

  test "deleting the opening post deletes the thread" do
    setup_user
    thread = create :forum_thread, user: @current_user
    first = create :forum_post, thread:, user: @current_user

    delete api_forum_post_path(first), headers: @headers, as: :json

    assert_response :ok
    assert thread.reload.deleted?
    assert response.parsed_body.dig("thread", "is_deleted")
    assert_equal thread.category.path_slug, response.parsed_body.dig("thread", "category", "path")
  end

  test "the opening post can't be deleted once someone else has replied" do
    setup_user
    thread = create :forum_thread, user: @current_user
    first = create :forum_post, thread:, user: @current_user
    create(:forum_post, thread:)

    delete api_forum_post_path(first), headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_thread_has_replies", response.parsed_body.dig("error", "type")
    refute thread.reload.deleted?
  end

  test "moderators can delete someone else's reply" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:)

    delete api_forum_post_path(reply), headers: @headers, as: :json

    assert_response :ok
    assert reply.reload.deleted?
  end

  test "other users can't delete a post" do
    setup_user
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create(:forum_post, thread:)

    delete api_forum_post_path(reply), headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_post_not_deletable", response.parsed_body.dig("error", "type")
    refute reply.reload.deleted?
  end

  test "a deleted post is a 404 to delete again, even for its author" do
    setup_user
    thread = create :forum_thread
    create(:forum_post, thread:)
    reply = create :forum_post, thread:, user: @current_user, deleted_at: Time.current

    delete api_forum_post_path(reply), headers: @headers, as: :json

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
    refute reply.reload.deleted?
  end

  guard_incorrect_token! :api_forum_posts_path

  test "the feed gives posts after the cursor, oldest first, with their threads" do
    setup_user
    category = Forum::Category.find(:support_translation)
    track = create :track, :random_slug
    thread = create :forum_thread, category:, track:, user: create(:user, handle: "asker"), title: "A question"
    first = create :forum_post, thread:, user: thread.user, content_markdown: "Hello **there**"
    second = create :forum_post, thread:, reply_to_post: first, user: @current_user
    third = create :forum_post, thread:, user: @current_user

    get api_forum_posts_path(since: first.id), headers: @headers, as: :json

    assert_response :ok
    assert_equal([second.id, third.id], response.parsed_body["posts"].map { |p| p["id"] })
    assert_equal({ "next_since" => third.id, "has_more" => false }, response.parsed_body["meta"])
    post = response.parsed_body["posts"].first
    assert_equal [2, 1, @current_user.handle], [post["number"], post["reply_to_post_number"], post.dig("author", "handle")]
    assert_equal Forum::SerializePost.(second, @current_user).keys.map(&:to_s).sort, (post.keys - ["thread"]).sort
    assert_equal(
      { "id" => thread.id, "title" => "A question", "slug" => thread.slug,
        "track_slug" => track.slug, "track_icon_url" => track.icon_url, "exercise_slug" => nil, "exercise_icon_url" => nil,
        "is_locked" => false, "is_pinned" => false, "is_deleted" => false,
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

    get api_forum_posts_path, headers: @headers, as: :json

    assert_equal([post.id], response.parsed_body["posts"].map { |p| p["id"] })
  end

  test "the feed pages with limit and next_since" do
    setup_user
    posts = Array.new(3) { create :forum_post }

    get api_forum_posts_path(limit: 2), headers: @headers, as: :json

    assert_equal(posts.first(2).map(&:id), response.parsed_body["posts"].map { |p| p["id"] })
    assert_equal({ "next_since" => posts[1].id, "has_more" => true }, response.parsed_body["meta"])

    get api_forum_posts_path(limit: 2, since: posts[1].id), headers: @headers, as: :json

    assert_equal([posts.last.id], response.parsed_body["posts"].map { |p| p["id"] })
    assert_equal({ "next_since" => posts.last.id, "has_more" => false }, response.parsed_body["meta"])
  end

  test "the feed is empty and keeps the cursor when there is nothing new" do
    setup_user
    post = create :forum_post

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

    get api_forum_posts_path(edited_since: "2026-12-02T00:00:00Z"), headers: @headers, as: :json

    assert_equal([edited.id], response.parsed_body["posts"].map { |p| p["id"] })
    assert_equal edited.edited_at.iso8601, response.parsed_body["posts"].first["edited_at"]
  end

  test "edited_since must be an ISO 8601 time" do
    setup_user

    get api_forum_posts_path(edited_since: "yesterday"), headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "forum_invalid_time", response.parsed_body.dig("error", "type")
    assert_equal "edited_since must be an ISO 8601 time.", response.parsed_body.dig("error", "message")
  end

  test "the feed hides the staff categories and deleted threads from normal users" do
    setup_user
    visible = create :forum_post
    create :forum_post, thread: create(:forum_thread, category: Forum::Category.find(:building_moderators))
    create :forum_post, thread: create(:forum_thread, deleted_at: Time.current)
    create :forum_post, thread: create(:forum_thread, category: Forum::Category.find(:building_maintainer_admins))

    get api_forum_posts_path, headers: @headers, as: :json

    assert_equal([visible.id], response.parsed_body["posts"].map { |p| p["id"] })
  end

  test "the feed gives moderators the Moderators category and deleted threads" do
    setup_user create(:user, roles: [:moderator])
    staff = create :forum_post, thread: create(:forum_thread, category: Forum::Category.find(:building_moderators))
    deleted = create :forum_post, thread: create(:forum_thread, deleted_at: Time.current)
    create :forum_post, thread: create(:forum_thread, category: Forum::Category.find(:building_maintainer_admins))

    get api_forum_posts_path, headers: @headers, as: :json

    assert_equal([staff.id, deleted.id], response.parsed_body["posts"].map { |p| p["id"] })
    assert_equal([false, true], response.parsed_body["posts"].map { |p| p.dig("thread", "is_deleted") })
  end

  test "the feed shows a deleted post as a placeholder to normal users" do
    thread = create :forum_thread
    deleted = create(:forum_post, thread:, content_markdown: "Secret words", deleted_at: Time.current)
    setup_user

    get api_forum_posts_path, headers: @headers, as: :json

    post = response.parsed_body["posts"].find { |p| p["id"] == deleted.id }
    assert_equal ["", true, nil], [post["content_markdown"], post["is_deleted"], post["author"]]
  end

  test "the feed shows a deleted post in full to moderators" do
    thread = create :forum_thread
    deleted = create(:forum_post, thread:, content_markdown: "Secret words", deleted_at: Time.current)
    setup_user create(:user, roles: [:moderator])

    get api_forum_posts_path, headers: @headers, as: :json

    post = response.parsed_body["posts"].find { |p| p["id"] == deleted.id }
    assert_equal ["Secret words", true], [post["content_markdown"], post["is_deleted"]]
  end

  test "the feed needs no onboarding" do
    setup_user(create(:user, :not_onboarded))
    post = create :forum_post

    get api_forum_posts_path, headers: @headers, as: :json

    assert_equal([post.id], response.parsed_body["posts"].map { |p| p["id"] })
  end
end

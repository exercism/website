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
  end

  test "a moderator can edit someone else's post in a closed thread, and the revision records them" do
    setup_user create(:user, roles: [:moderator])
    forum_post = create :forum_post, content_markdown: "Old", thread: create(:forum_thread, closed_at: Time.current)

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

  test "an author can't edit a post in a closed thread" do
    setup_user
    forum_post = create :forum_post, user: @current_user, content_markdown: "Old",
      thread: create(:forum_thread, closed_at: Time.current)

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

  test "the author can delete a reply in a closed thread" do
    setup_user
    thread = create :forum_thread, closed_at: Time.current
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
end

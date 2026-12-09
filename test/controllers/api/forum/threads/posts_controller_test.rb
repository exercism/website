require_relative "../../base_test_case"

class API::Forum::Threads::PostsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_thread_posts_path, args: 1, method: :post

  test "create adds a reply and returns it with the thread" do
    setup_user
    thread = create :forum_thread
    first = create(:forum_post, thread:)

    post api_forum_thread_posts_path(thread), params: { content_markdown: "A reply", reply_to_post_id: first.id },
      headers: @headers, as: :json

    assert_response :created
    reply = Forum::Post.last
    assert_equal first, reply.reply_to_post
    assert_equal 2, response.parsed_body.dig("post", "number")
    assert_equal "<p>A reply</p>\n", response.parsed_body.dig("post", "content_html")
    assert_equal 1, response.parsed_body.dig("post", "reply_to_post_number")
    assert_equal 2, response.parsed_body.dig("thread", "posts_count")
    assert_equal @current_user.handle, response.parsed_body.dig("thread", "last_poster", "handle")
  end

  test "create has what the writer can do with their new post" do
    setup_user
    thread = create :forum_thread
    create(:forum_post, thread:)

    post api_forum_thread_posts_path(thread), params: { content_markdown: "A reply" }, headers: @headers, as: :json

    reply = Forum::Post.last
    assert_equal [reply.id], response.parsed_body.dig("viewer_state", "editable_post_ids")
    assert_equal [reply.id], response.parsed_body.dig("viewer_state", "deletable_post_ids")
    refute response.parsed_body.dig("viewer_state", "can_mark_resolution")
  end

  test "create makes the writer watch the thread, and says so in the viewer state" do
    setup_user
    thread = create :forum_thread
    create(:forum_post, thread:)

    post api_forum_thread_posts_path(thread), params: { content_markdown: "A reply" }, headers: @headers, as: :json

    assert Forum::ThreadWatch.find_by!(user: @current_user, thread:).watching?
    assert response.parsed_body.dig("viewer_state", "is_watching")
  end

  test "create leaves a muted thread muted" do
    setup_user
    thread = create :forum_thread
    create(:forum_post, thread:)
    create :forum_thread_watch, user: @current_user, thread:, watching: false

    post api_forum_thread_posts_path(thread), params: { content_markdown: "A reply" }, headers: @headers, as: :json

    refute Forum::ThreadWatch.find_by!(user: @current_user, thread:).watching?
    refute response.parsed_body.dig("viewer_state", "is_watching")
  end

  test "create marks the new post as read by the writer" do
    setup_user
    thread = create :forum_thread
    create(:forum_post, thread:)

    post api_forum_thread_posts_path(thread), params: { content_markdown: "A reply" }, headers: @headers, as: :json

    assert_equal 2, Forum::ThreadReading.find_by(user: @current_user, thread:).last_read_post_number
  end

  test "create sends validation errors" do
    setup_user
    thread = create :forum_thread

    post api_forum_thread_posts_path(thread), params: { content_markdown: "" }, headers: @headers, as: :json

    assert_response :bad_request
    assert response.parsed_body.dig("error", "errors", "content_markdown").present?
    assert_equal 0, thread.posts.count
  end

  test "create is refused in a closed thread" do
    setup_user
    thread = create :forum_thread, closed_at: Time.current

    post api_forum_thread_posts_path(thread), params: { content_markdown: "A reply" }, headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_thread_closed", response.parsed_body.dig("error", "type")
    assert_equal 0, thread.posts.count
  end

  test "create is refused for a reply to a post in another thread" do
    setup_user
    thread = create :forum_thread

    post api_forum_thread_posts_path(thread), params: { content_markdown: "A reply", reply_to_post_id: create(:forum_post).id },
      headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "forum_post_not_in_thread", response.parsed_body.dig("error", "type")
    assert_equal 0, thread.posts.count
  end

  test "create is refused for a reply to a deleted post" do
    setup_user
    thread = create :forum_thread
    create(:forum_post, thread:)
    deleted = create(:forum_post, thread:, deleted_at: Time.current)

    post api_forum_thread_posts_path(thread), params: { content_markdown: "A reply", reply_to_post_id: deleted.id },
      headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "forum_post_deleted", response.parsed_body.dig("error", "type")
    assert_equal 2, thread.posts.count
  end

  test "create needs an onboarded user" do
    setup_user(create(:user, :not_onboarded))
    thread = create :forum_thread

    post api_forum_thread_posts_path(thread), params: { content_markdown: "Hello there" }, headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "not_onboarded", response.parsed_body.dig("error", "type")
    assert_equal 0, thread.posts.count
  end

  test "create is limited to 20 posts in 10 minutes, and 5 in a minute" do
    setup_user
    thread = create :forum_thread

    { forum_posts: 20, forum_posts_burst: 5 }.each do |name, max|
      Rails.cache.clear
      Rails.cache.write("rate-limit:#{name}:#{@current_user.id}", max)

      post api_forum_thread_posts_path(thread), params: { content_markdown: "A reply" }, headers: @headers, as: :json

      assert_response :too_many_requests
    end
    assert_equal 0, thread.posts.count
  end

  test "create has no post limits for moderators" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread
    Rails.cache.write("rate-limit:forum_posts:#{@current_user.id}", 20)
    Rails.cache.write("rate-limit:forum_posts_burst:#{@current_user.id}", 5)

    post api_forum_thread_posts_path(thread), params: { content_markdown: "A reply" }, headers: @headers, as: :json

    assert_response :created
  end

  test "create 404s for a thread in the Moderators category" do
    setup_user
    thread = create :forum_thread, category: Forum::Category.find(:building_moderators)

    post api_forum_thread_posts_path(thread), params: { content_markdown: "A reply" }, headers: @headers, as: :json

    assert_response :not_found
  end

  test "create 404s for a deleted thread, even to its author" do
    setup_user
    thread = create :forum_thread, user: @current_user, deleted_at: Time.current

    post api_forum_thread_posts_path(thread), params: { content_markdown: "A reply" }, headers: @headers, as: :json

    assert_response :not_found
  end

  test "create is refused for moderators in a deleted thread" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread, deleted_at: Time.current

    post api_forum_thread_posts_path(thread), params: { content_markdown: "A reply" }, headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_thread_deleted", response.parsed_body.dig("error", "type")
    assert_equal 0, thread.posts.count
  end
end

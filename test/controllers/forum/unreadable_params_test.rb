require_relative "../api/base_test_case"

# Params that a person or a bot can type, which the forum reads as if they
# weren't there, or as the nearest number it can use.
class Forum::UnreadableParamsTest < API::BaseTestCase
  setup do
    @thread = create :forum_thread
    create :forum_post, thread: @thread, user: @thread.user
  end

  HUGE = "99999999999999999999".freeze

  test "the pages read a page or post number that is too big or not a number" do
    [
      "/forum?page=#{HUGE}", "/forum?page[a]=1", "/forum?page[]=1", "/forum?mine[a]=1&status[a]=1&filter[a]=1",
      "/forum/t/#{@thread.slug}/#{@thread.id}?page=#{HUGE}", "/forum/t/#{@thread.slug}/#{@thread.id}?page[a]=1",
      "/forum/t/#{@thread.slug}/#{@thread.id}/#{HUGE}",
      "/forum/search?q=hello&page=#{HUGE}", "/forum/search?q[a]=1&page[a]=1"
    ].each do |path|
      get path

      assert_response :ok, path
    end
  end

  test "the JSON endpoints read a number that is too big or not a number" do
    setup_user
    [
      "/api/v2/forum/threads/#{@thread.id}?page=#{HUGE}", "/api/v2/forum/threads/#{@thread.id}?page[a]=1&per_page[a]=1",
      "/api/v2/forum/search?q=hello&page=#{HUGE}", "/api/v2/forum/search?q[a]=1&page[a]=1&per_page[a]=1",
      "/api/v2/forum/posts?since=#{HUGE}", "/api/v2/forum/posts?since[a]=1&limit[a]=1"
    ].each do |path|
      get path, headers: @headers

      assert_response :ok, path
    end
  end

  test "a search for a track or category that isn't a name finds none" do
    setup_user

    get "/api/v2/forum/search?q=hello&track[a]=1", headers: @headers
    assert_response :not_found
    get "/api/v2/forum/search?q=hello&category[a]=1", headers: @headers
    assert_response :not_found
  end

  test "the filter counts leave out choices they can't read" do
    setup_user

    get "/api/v2/forum/threads/filter_counts", params: { list: "/forum?mine=%FF&status=%FF" }, headers: @headers
    assert_response :ok

    list = "/forum?#{(1..5000).map { |i| "a#{i}=1" }.join('&')}"
    get "/api/v2/forum/threads/filter_counts", params: { list: }, headers: @headers
    assert_response :not_found
  end

  test "a JSON object in place of a title or a post is refused" do
    setup_user

    post api_forum_threads_path, params: {
      category_id: "programming", title: { text: "A long enough title" }, content_markdown: { text: "Hello" }
    }, headers: @headers, as: :json
    assert_response :bad_request
    assert_equal 0, Forum::Thread.where(title: '{"text" => "A long enough title"}').count

    post api_forum_thread_posts_path(@thread), params: { content_markdown: { text: "Hello" } }, headers: @headers, as: :json
    assert_response :bad_request
    assert_equal 1, @thread.posts.count
  end
end

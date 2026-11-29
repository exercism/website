require_relative "../base_test_case"

class API::Forum::ThreadsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_threads_path, method: :post

  test "filter needs a signed-in user" do
    get api_forum_threads_path(filter: "unread"), as: :json

    assert_response :unauthorized
    assert_equal "private, no-store", response.headers["Cache-Control"]
  end

  test "filter=unread lists the user's unread threads" do
    setup_user
    thread = create :forum_thread, posts_count: 3
    create :forum_thread_reading, user: @current_user, thread:, last_read_post_number: 1

    get api_forum_threads_path(filter: "unread"), headers: @headers, as: :json

    assert_response :ok
    assert_equal "private, no-store", response.headers["Cache-Control"]
    assert_equal([thread.id], response.parsed_body["results"].map { |t| t["id"] })
  end

  test "filter=new lists new threads" do
    setup_user
    thread = create :forum_thread

    get api_forum_threads_path(filter: "new"), headers: @headers, as: :json

    assert_equal([thread.id], response.parsed_body["results"].map { |t| t["id"] })
  end

  test "rejects an unknown filter" do
    setup_user

    get api_forum_threads_path(filter: "liked"), headers: @headers, as: :json

    assert_response :bad_request
  end

  test "create makes a thread" do
    setup_user
    category = create :forum_category

    post api_forum_threads_path, params: {
      category_id: category.id, title: "My new thread", content_markdown: "Hello", tag_names: ["ruby"]
    }, headers: @headers, as: :json

    assert_response :created
    thread = Forum::Thread.last
    assert_equal @current_user, thread.user
    assert_equal thread.id, response.parsed_body["thread"]["id"]
    assert_equal ["ruby"], response.parsed_body["thread"]["tags"]
    assert_equal "<p>Hello</p>\n", response.parsed_body["post"]["content_html"]
  end

  test "create reports validation errors" do
    setup_user

    post api_forum_threads_path, params: { category_id: create(:forum_category).id, title: "Hi", content_markdown: "x" },
      headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "failed_validations", response.parsed_body["error"]["type"]
  end

  test "create will not post into a staff-only category for non-staff" do
    setup_user

    post api_forum_threads_path, params: {
      category_id: create(:forum_category, :staff_only).id, title: "Sneaky thread", content_markdown: "x"
    }, headers: @headers, as: :json

    assert_response :not_found
  end

  test "create is limited to 5 threads in 10 minutes" do
    setup_user
    Rails.cache.write("rate-limit:forum_threads:#{@current_user.id}", 5)

    post api_forum_threads_path, params: {
      category_id: create(:forum_category).id, title: "One too many", content_markdown: "x"
    }, headers: @headers, as: :json

    assert_response :too_many_requests
    assert_equal 0, Forum::Thread.count
  end

  test "create answers a signed-out request privately" do
    post api_forum_threads_path, params: { category_id: create(:forum_category).id }, as: :json

    assert_response :unauthorized
    assert_equal "private, no-store", response.headers["Cache-Control"]
  end
end

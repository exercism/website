require_relative "../../base_test_case"

class API::Forum::Threads::TitlesControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_thread_title_path, args: 1, method: :patch

  setup do
    @author = create :user
    @thread = create :forum_thread, user: @author, title: "An old title"
    create :forum_post, thread: @thread, user: @author
  end

  test "the author can rename their thread" do
    setup_user(@author)

    patch api_forum_thread_title_path(@thread), params: { title: "  A new title  " }, headers: @headers, as: :json

    assert_response :ok
    assert_equal "A new title", @thread.reload.title
    assert_equal "A new title", response.parsed_body.dig("thread", "title")
    assert_equal "a-new-title", response.parsed_body.dig("thread", "slug")
  end

  test "a moderator can rename someone else's thread, locked threads included" do
    setup_user create(:user, roles: [:moderator])
    @thread.update!(locked_at: Time.current)

    patch api_forum_thread_title_path(@thread), params: { title: "A new title" }, headers: @headers, as: :json

    assert_response :ok
    assert_equal "A new title", @thread.reload.title
  end

  test "other users can't rename a thread" do
    setup_user

    patch api_forum_thread_title_path(@thread), params: { title: "A new title" }, headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_thread_title_not_editable", response.parsed_body.dig("error", "type")
    assert_equal "An old title", @thread.reload.title
  end

  test "the author can't rename a locked thread" do
    setup_user(@author)
    @thread.update!(locked_at: Time.current)

    patch api_forum_thread_title_path(@thread), params: { title: "A new title" }, headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "An old title", @thread.reload.title
  end

  test "the author can't rename a thread while its opening post is flagged or deleted" do
    setup_user(@author)

    [{ moderation_status: :flagged }, { deleted_at: Time.current }].each do |change|
      @thread.first_post.update!(moderation_status: :skipped, deleted_at: nil, **change)

      patch api_forum_thread_title_path(@thread), params: { title: "A new title" }, headers: @headers, as: :json

      assert_response :forbidden
      assert_equal "An old title", @thread.reload.title
    end
  end

  test "a moderator can rename a thread while its opening post is flagged or deleted" do
    setup_user create(:user, roles: [:moderator])
    @thread.first_post.update!(moderation_status: :flagged, deleted_at: Time.current)

    patch api_forum_thread_title_path(@thread), params: { title: "A new title" }, headers: @headers, as: :json

    assert_response :ok
    assert_equal "A new title", @thread.reload.title
  end

  test "sends validation errors" do
    setup_user(@author)

    patch api_forum_thread_title_path(@thread), params: { title: "Hi" }, headers: @headers, as: :json

    assert_response :bad_request
    assert response.parsed_body.dig("error", "errors", "title").present?
    assert_equal "An old title", @thread.reload.title
  end

  test "is limited to 5 a minute, with post edits" do
    setup_user(@author)
    Rails.cache.write("rate-limit:forum_edits:#{@current_user.id}", 5)

    patch api_forum_thread_title_path(@thread), params: { title: "A new title" }, headers: @headers, as: :json

    assert_response :too_many_requests
    assert_equal "An old title", @thread.reload.title
  end
end

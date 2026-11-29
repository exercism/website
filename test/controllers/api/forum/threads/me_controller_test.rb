require_relative "../../base_test_case"

class API::Forum::Threads::MeControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_thread_me_path, args: 1

  test "returns the user's state in the thread" do
    setup_user
    thread = create :forum_thread, user: @current_user
    mine = create :forum_post, thread:, user: @current_user
    theirs = create :forum_post, thread: thread
    Forum::Post::Like.(theirs, @current_user)
    create :forum_thread_reading, user: @current_user, thread:, last_read_post_number: 2

    get api_forum_thread_me_path(thread), headers: @headers, as: :json

    assert_response :ok
    assert_equal "private, no-store", response.headers["Cache-Control"]
    assert_equal({
      "liked_post_ids" => [theirs.id],
      "editable_post_ids" => [mine.id],
      "can_mark_solution" => true,
      "can_reply" => true,
      "last_read_post_number" => 2
    }, response.parsed_body)
  end

  test "404s for a staff-only thread" do
    setup_user
    thread = create :forum_thread, category: create(:forum_category, :staff_only)

    get api_forum_thread_me_path(thread), headers: @headers, as: :json

    assert_response :not_found
  end

  test "a user who hasn't onboarded can read their view of a thread" do
    setup_user(create(:user, :not_onboarded))
    thread = create :forum_thread

    get api_forum_thread_me_path(thread), headers: @headers, as: :json

    assert_response :ok
  end
end

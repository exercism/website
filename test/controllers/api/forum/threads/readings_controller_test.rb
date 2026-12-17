require_relative "../../base_test_case"

class API::Forum::Threads::ReadingsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_thread_reading_path, args: 1, method: :patch
  guard_incorrect_token! :api_forum_thread_reading_path, args: 1, method: :get

  test "says how far the user has read" do
    setup_user
    thread = create :forum_thread
    3.times { create :forum_post, thread: }
    create :forum_thread_reading, user: @current_user, thread:, last_read_post_number: 2

    get api_forum_thread_reading_path(thread), headers: @headers, as: :json

    assert_response :ok
    assert_equal({ "last_read_post_number" => 2 }, response.parsed_body)
  end

  test "says nothing is read before the user opens the thread" do
    setup_user
    thread = create :forum_thread

    get api_forum_thread_reading_path(thread), headers: @headers, as: :json

    assert_response :ok
    assert_equal({ "last_read_post_number" => 0 }, response.parsed_body)
  end

  test "a thread the user can't see is not found" do
    setup_user
    thread = create :forum_thread, category: Forum::Category.find(:building_moderators)

    get api_forum_thread_reading_path(thread), headers: @headers, as: :json

    assert_response :not_found
  end

  test "records how far the user has read" do
    setup_user
    thread = create :forum_thread
    2.times { create :forum_post, thread: }

    patch api_forum_thread_reading_path(thread), params: { post_number: 2 }, headers: @headers, as: :json

    assert_response :ok
    assert_equal({ "last_read_post_number" => 2 }, response.parsed_body)
  end
end

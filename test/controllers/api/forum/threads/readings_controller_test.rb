require_relative "../../base_test_case"

class API::Forum::Threads::ReadingsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_thread_reading_path, args: 1, method: :patch

  test "records how far the user has read" do
    setup_user
    thread = create :forum_thread
    2.times { create :forum_post, thread: }

    patch api_forum_thread_reading_path(thread), params: { post_number: 2 }, headers: @headers, as: :json

    assert_response :ok
    assert_equal({ "last_read_post_number" => 2 }, response.parsed_body)
  end
end

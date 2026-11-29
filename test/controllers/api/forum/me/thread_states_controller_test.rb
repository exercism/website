require_relative "../../base_test_case"

class API::Forum::Me::ThreadStatesControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_me_thread_states_path

  test "returns states keyed by thread id" do
    setup_user
    thread = create :forum_thread, posts_count: 3
    create :forum_thread_reading, user: @current_user, thread:, last_read_post_number: 1

    get api_forum_me_thread_states_path(ids: "#{thread.id},abc"), headers: @headers, as: :json

    assert_response :ok
    assert_equal "private, no-store", response.headers["Cache-Control"]
    assert_equal({
      thread.id.to_s => { "last_read_post_number" => 1, "unread_count" => 2, "is_new" => false }
    }, response.parsed_body["thread_states"])
  end
end

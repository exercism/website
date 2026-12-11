require_relative "../../base_test_case"

class API::Forum::Threads::WatchesControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_thread_watch_path, args: 1, method: :post
  guard_incorrect_token! :api_forum_thread_watch_path, args: 1, method: :delete

  test "watches and unwatches a thread" do
    setup_user
    thread = create :forum_thread
    create :forum_thread_watch, thread:, watching: true

    post api_forum_thread_watch_path(thread), headers: @headers, as: :json
    assert_response :ok
    assert_equal({ "is_watching" => true, "watchers_count" => 2 }, response.parsed_body)
    assert Forum::ThreadWatch.find_by!(user: @current_user, thread:).watching?

    delete api_forum_thread_watch_path(thread), headers: @headers, as: :json
    assert_response :ok
    assert_equal({ "is_watching" => false, "watchers_count" => 1 }, response.parsed_body)
    refute Forum::ThreadWatch.find_by!(user: @current_user, thread:).watching?
  end

  test "a thread the user can't see is not found" do
    setup_user
    thread = create :forum_thread, category: Forum::Category.find(:building_moderators)

    post api_forum_thread_watch_path(thread), headers: @headers, as: :json

    assert_response :not_found
    refute Forum::ThreadWatch.exists?
  end
end

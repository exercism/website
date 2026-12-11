require_relative "../base_test_case"

class API::Forum::ThreadFilterCountsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_thread_filter_counts_path

  test "counts the choices for the list given" do
    setup_user
    category = Forum::Category.find(:programming)
    create :forum_thread, category:, user: @current_user
    create :forum_thread, user: @current_user

    get api_forum_thread_filter_counts_path(list: "/forum/programming?status=unresolved"), headers: @headers, as: :json

    assert_response :ok
    assert_equal({ "started" => 1, "involved" => 0, "watching" => 0 }, response.parsed_body["mine"])
    assert_equal({ "resolved" => 0, "unresolved" => 1 }, response.parsed_body["status"])
  end

  test "counts every thread for the list of all threads" do
    setup_user
    2.times { create :forum_thread, user: @current_user }

    get api_forum_thread_filter_counts_path(list: "/forum"), headers: @headers, as: :json

    assert_equal 2, response.parsed_body.dig("mine", "started")
  end

  test "counts the choices for a list in another locale" do
    setup_user
    category = Forum::Category.find(:programming)
    create :forum_thread, category:, user: @current_user
    create :forum_thread, user: @current_user

    get api_forum_thread_filter_counts_path(list: "/de/forum/programming"), headers: @headers, as: :json

    assert_response :ok
    assert_equal 1, response.parsed_body.dig("mine", "started")
  end

  test "a list the user can't see is a 404" do
    setup_user

    get api_forum_thread_filter_counts_path(list: "/forum/building-exercism/moderators"), headers: @headers, as: :json

    assert_response :not_found
    assert_equal "forum_list_not_found", response.parsed_body.dig("error", "type")
  end
end

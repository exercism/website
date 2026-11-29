require_relative "../base_test_case"

# The forum's front-end makes several signed-in reads on every page, so they
# have a larger allowance than the site-wide 60 a minute.
class API::Forum::ReadRateLimitsTest < API::BaseTestCase
  test "signed-in reads have their own allowance, apart from the site-wide limit" do
    setup_user
    thread = create :forum_thread, user: @current_user
    post_record = create :forum_post, thread:, user: @current_user

    paths = [
      api_forum_me_categories_path,
      api_forum_me_thread_states_path(ids: thread.id),
      api_forum_thread_me_path(thread),
      api_forum_post_revisions_path(post_record),
      api_forum_draft_path("new-thread")
    ]

    paths.each do |path|
      Rails.cache.write("rate-limit:#{@current_user.id}", 60)
      Rails.cache.write("rate-limit:forum_reads:#{@current_user.id}", 0)
      get path, headers: @headers, as: :json
      refute_equal 429, response.status, path

      Rails.cache.write("rate-limit:forum_reads:#{@current_user.id}", 300)
      get path, headers: @headers, as: :json
      assert_response :too_many_requests, path
    end
  end

  test "the current user call has its own allowance" do
    user = create :user
    sign_in!(user)
    Rails.cache.write("rate-limit:#{user.id}", 60)

    get api_current_user_path, as: :json
    assert_response :ok

    Rails.cache.write("rate-limit:forum_reads:#{user.id}", 300)
    get api_current_user_path, as: :json
    assert_response :too_many_requests
  end
end

require "test_helper"

class UserRateLimitTest < ActionDispatch::IntegrationTest
  test "normal users get 60 requests a minute" do
    assert_user_rate_limit 60, create(:user)
  end

  test "trusted users get 120 requests a minute" do
    assert_user_rate_limit 120, create(:user, moderation_status: :approved)
  end

  test "supermentors, moderators and maintainers get 300 requests a minute" do
    %i[supermentor moderator maintainer].each do |role|
      assert_user_rate_limit 300, create(:user, roles: [role])
    end
  end

  test "a forged user ID cookie gets no higher limit" do
    user = create :user
    trusted_user = create :user, roles: [:moderator]

    cookies["_exercism_user_id"] = trusted_user.id

    assert_user_rate_limit 60, user
  end

  private
  # This fills the count up to one below the limit, so the test doesn't make hundreds of requests.
  def assert_user_rate_limit(limit, user)
    sign_in!(user)

    freeze_time do
      Rails.cache.write("rate-limit:#{user.id}", limit - 1, expires_in: 1.minute)

      get api_tracks_path, as: :json
      assert_response :ok

      get api_tracks_path, as: :json
      assert_response :too_many_requests
    end

    sign_out user
  end
end

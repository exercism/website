require_relative '../base_test_case'

module API
  module Users
    class PublicControllerTest < API::BaseTestCase
      test "returns serialized user" do
        user = create :user, handle: 'iHiD', flair: :insider, reputation: 12_400
        create(:user_profile, user:)
        track = create :track, slug: 'ruby'
        create(:user_reputation_token, user:, track:)

        get api_public_user_path('iHiD'), as: :json

        assert_response :ok
        assert_equal SerializePublicUser.(user.reload).to_json, response.body
      end

      test "returns 404 for unknown user" do
        get api_public_user_path('nobody'), as: :json

        assert_response :not_found
        assert_equal "user_not_found", response.parsed_body["error"]["type"]
      end

      test "sets public cache headers outside development and test" do
        create :user, handle: 'iHiD'
        Rails.env.stubs(:test?).returns(false)
        Rails.env.stubs(:development?).returns(false)

        get api_public_user_path('iHiD'), as: :json

        cache_control = response.headers["Cache-Control"]
        assert_includes cache_control, "public"
        assert_includes cache_control, "max-age=3600"
        s_maxage = cache_control[/s-maxage=(\d+)/, 1].to_i
        assert s_maxage <= 1.hour.to_i
        assert s_maxage >= (1.hour.to_i * 0.9).to_i
        assert_nil response.headers["Set-Cookie"]
      end

      test "sets no public cache header in test" do
        create :user, handle: 'iHiD'

        get api_public_user_path('iHiD'), as: :json

        refute_includes response.headers["Cache-Control"].to_s, "public"
      end

      test "does not set any cookies" do
        create :user, handle: 'iHiD'

        get api_public_user_path('iHiD'), as: :json

        assert_response :ok
        assert_nil response.headers["Set-Cookie"]
      end

      test "does not set any cookies for a signed in user" do
        user = create :user, handle: 'iHiD'
        sign_in!(user)

        get api_public_user_path('iHiD'), as: :json

        assert_response :ok
        assert_nil response.headers["Set-Cookie"]
      end
    end
  end
end

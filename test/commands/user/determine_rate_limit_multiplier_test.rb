require "test_helper"

class User::DetermineRateLimitMultiplierTest < ActiveSupport::TestCase
  test "a normal user gets the normal limits" do
    user = create :user, roles: []
    refute user.trusted?

    assert_equal 1, User::DetermineRateLimitMultiplier.(user_id: user.id)
  end

  test "a trusted user gets twice the limits" do
    user = create :user, roles: [], moderation_status: :approved
    assert user.trusted?

    assert_equal 2, User::DetermineRateLimitMultiplier.(user_id: user.id)
  end

  test "supermentors, moderators, maintainers and admins get five times the limits" do
    %i[supermentor moderator maintainer maintainer_admin admin].each do |role|
      user = create :user, roles: [role]

      assert_equal 5, User::DetermineRateLimitMultiplier.(user_id: user.id), role
    end
  end

  test "staff get the trusted limits" do
    user = create :user, roles: [:staff]

    assert_equal 2, User::DetermineRateLimitMultiplier.(user_id: user.id)
  end

  test "a disabled user gets the normal limits" do
    user = create :user, roles: [:moderator], moderation_status: :disabled

    assert_equal 1, User::DetermineRateLimitMultiplier.(user_id: user.id)
  end

  test "no user gets the normal limits" do
    assert_equal 1, User::DetermineRateLimitMultiplier.(user_id: nil)
    assert_equal 1, User::DetermineRateLimitMultiplier.()
    assert_equal 1, User::DetermineRateLimitMultiplier.(user_id: -1)
  end

  test "the answer is cached" do
    user = create :user, roles: []
    assert_equal 1, User::DetermineRateLimitMultiplier.(user_id: user.id)

    user.update!(roles: [:moderator])
    assert_equal 1, User::DetermineRateLimitMultiplier.(user_id: user.id)

    travel User::DetermineRateLimitMultiplier::CACHE_EXPIRY + 1.second do
      assert_equal 5, User::DetermineRateLimitMultiplier.(user_id: user.id)
    end
  end

  test "a loaded user is used without looking it up again" do
    user = create :user, roles: [:moderator]

    assert_no_queries_match(/FROM "users"/) do
      assert_equal 5, User::DetermineRateLimitMultiplier.(user:)
    end
  end

  test "a loaded user and its ID share the cache" do
    user = create :user, roles: []
    assert_equal 1, User::DetermineRateLimitMultiplier.(user:)

    user.update!(roles: [:moderator])
    assert_equal 1, User::DetermineRateLimitMultiplier.(user_id: user.id)
  end
end

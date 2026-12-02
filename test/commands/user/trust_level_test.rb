require "test_helper"

class User::TrustLevelTest < ActiveSupport::TestCase
  test "untrusted by default" do
    user = create :user, roles: []

    assert_equal :untrusted, User::TrustLevel.(user)
    assert user.untrusted?
    refute user.maturing?
    refute user.trusted?
  end

  test "an approved user is trusted" do
    assert_equal :trusted, User::TrustLevel.(create(:user, moderation_status: :approved))
  end

  test "staff, maintainer, moderator and supermentor roles are trusted" do
    %i[staff maintainer moderator supermentor].each do |role|
      assert_equal :trusted, User::TrustLevel.(create(:user, roles: [role])), role
    end
  end

  test "the mentor role is not enough" do
    user = create :user, roles: []
    assert user.mentor?

    assert_equal :untrusted, User::TrustLevel.(user)
  end

  test "an insider is maturing" do
    user = create :user, roles: []
    user.data.update!(insiders_status: :active)

    assert_equal :maturing, User::TrustLevel.(user.reload)
  end

  test "reputation from everything except publishing counts" do
    user = create :user, roles: []
    create(:user_published_solution_reputation_token, user:).update_column(:value, 300)
    user.update!(reputation: 300)
    assert_equal :untrusted, User::TrustLevel.(user)

    create :user_arbitrary_reputation_token, user:, params: { arbitrary_value: 10, arbitrary_reason: "Test" }
    user.update!(reputation: 310)
    assert_equal :maturing, User::TrustLevel.(user)

    create :user_arbitrary_reputation_token, user:, params: { arbitrary_value: 190, arbitrary_reason: "Test" }
    user.update!(reputation: 500)
    assert_equal :trusted, User::TrustLevel.(user)
  end

  test "finished mentoring sessions as the mentor count" do
    user = create :user, roles: []
    mentorship = create(:user_track_mentorship, user:)

    mentorship.update!(num_finished_discussions: 4)
    assert_equal :untrusted, User::TrustLevel.(user)

    mentorship.update!(num_finished_discussions: 5)
    assert_equal :maturing, User::TrustLevel.(user)

    mentorship.update!(num_finished_discussions: 20)
    assert_equal :trusted, User::TrustLevel.(user)
  end
end

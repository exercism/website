require "test_helper"

class Moderation::TrustLevelTest < ActiveSupport::TestCase
  test "untrusted by default" do
    user = create :user, roles: []

    assert_equal :untrusted, Moderation::TrustLevel.(user)
    assert user.untrusted?
    refute user.maturing?
    refute user.trusted?
  end

  test "an approved user is trusted" do
    assert_equal :trusted, Moderation::TrustLevel.(create(:user, moderation_status: :approved))
  end

  test "iHiD and the system user are trusted" do
    assert_equal :trusted, Moderation::TrustLevel.(create(:user, :system, roles: []))
    assert_equal :trusted, Moderation::TrustLevel.(create(:user, id: User::IHID_USER_ID, roles: []))
  end

  test "staff, maintainer, moderator and supermentor roles are trusted" do
    %i[staff maintainer moderator supermentor].each do |role|
      assert_equal :trusted, Moderation::TrustLevel.(create(:user, roles: [role])), role
    end
  end

  test "the mentor role is not enough" do
    user = create :user, roles: []
    assert user.mentor?

    assert_equal :untrusted, Moderation::TrustLevel.(user)
  end

  test "an insider is maturing" do
    user = create :user, roles: []
    user.data.update!(insiders_status: :active)

    assert_equal :maturing, Moderation::TrustLevel.(user.reload)
  end

  test "reputation from everything except publishing counts" do
    user = create :user, roles: []
    create(:user_published_solution_reputation_token, user:).update_column(:value, 300)
    user.update!(reputation: 300)
    assert_equal :untrusted, Moderation::TrustLevel.(user)

    create :user_arbitrary_reputation_token, user:, params: { arbitrary_value: 10, arbitrary_reason: "Test" }
    user.update!(reputation: 310)
    assert_equal :maturing, Moderation::TrustLevel.(user)

    create :user_arbitrary_reputation_token, user:, params: { arbitrary_value: 190, arbitrary_reason: "Test" }
    user.update!(reputation: 500)
    assert_equal :trusted, Moderation::TrustLevel.(user)
  end

  test "discussions as the mentor rated good or great count" do
    user = create :user, roles: []
    create(:mentor_discussion, :student_finished, mentor: user, rating: :acceptable)
    create(:mentor_discussion, :student_finished, mentor: user, rating: :problematic)
    create(:mentor_discussion, :student_finished, mentor: user, rating: nil)
    create(:mentor_discussion, :student_timed_out, mentor: user, rating: :great)
    create(:mentor_discussion, :mentor_timed_out, mentor: user, rating: :good)
    assert_equal :untrusted, Moderation::TrustLevel.(user)

    create_list(:mentor_discussion, 2, :student_finished, mentor: user, rating: :good)
    assert_equal :untrusted, Moderation::TrustLevel.(user)

    create(:mentor_discussion, :mentor_finished, mentor: user, rating: :great)
    assert_equal :maturing, Moderation::TrustLevel.(user)

    create_list(:mentor_discussion, 16, :student_finished, mentor: user, rating: :great)
    assert_equal :maturing, Moderation::TrustLevel.(user)

    create(:mentor_discussion, :student_finished, mentor: user, rating: :great)
    assert_equal :trusted, Moderation::TrustLevel.(user)
  end

  test "three finished discussions as a student with a trusted mentor make a user maturing" do
    student = create :user, roles: []
    trusted_mentor = create :user, roles: [:staff]
    untrusted_mentor = create :user, roles: []
    solution = create :practice_solution, user: student

    2.times { create :mentor_discussion, :student_finished, solution:, mentor: trusted_mentor }
    create :mentor_discussion, :student_finished, solution:, mentor: untrusted_mentor
    create :mentor_discussion, :student_timed_out, solution:, mentor: trusted_mentor
    assert_equal :untrusted, Moderation::TrustLevel.(student)

    create :mentor_discussion, :mentor_finished, solution:, mentor: trusted_mentor
    assert_equal :maturing, Moderation::TrustLevel.(student)
  end

  test "mentors who mentor each other do not send the check round in circles" do
    first = create :user, roles: []
    second = create :user, roles: []
    create :mentor_discussion, :student_finished, mentor: first, solution: create(:practice_solution, user: second)
    create :mentor_discussion, :student_finished, mentor: second, solution: create(:practice_solution, user: first)

    assert_equal :untrusted, Moderation::TrustLevel.(first)
  end

  test "forum posts that others can see count towards maturing and trusted" do
    user = create :user, roles: []
    thread = create :forum_thread
    create_list(:forum_post, 9, thread:, user:)
    create :forum_post, thread:, user:, moderation_status: :flagged
    create :forum_post, thread:, user:, deleted_at: Time.current

    assert_equal :untrusted, Moderation::TrustLevel.(user)

    create(:forum_post, thread:, user:, moderation_status: :checked)
    assert_equal :maturing, Moderation::TrustLevel.(user)

    create_list(:forum_post, 10, thread:, user:)
    assert_equal :trusted, Moderation::TrustLevel.(user)
  end
end

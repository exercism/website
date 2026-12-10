require "test_helper"

class User::ModerationTest < ActiveSupport::TestCase
  test "trusted? doesn't work out the full trust level" do
    Moderation::TrustLevel.expects(:call).never

    refute create(:user, roles: []).trusted?
  end

  test "trusted? is worked out again after the trust level is cleared" do
    user = create :user, roles: []
    refute user.trusted?

    user.update_columns(moderation_status: :approved)
    user.clear_trust_level!

    assert user.trusted?
  end

  def untrusted(**attrs) = create(:user, roles: [], **attrs)
  def maturing(**attrs) = create(:user, roles: [], **attrs).tap { |user| user.data.update!(insiders_status: :active) }.reload
  def trusted(**attrs) = create(:user, roles: [:staff], **attrs)

  test "provisional_content_status follows trust level" do
    assert_equal :unchecked_presume_unsafe, untrusted.provisional_content_status
    assert_equal :unchecked_presume_safe, maturing.provisional_content_status
    assert_equal :skipped, trusted.provisional_content_status
  end

  test "exempt users are trusted" do
    assert create(:user, :system, roles: []).trusted?
    assert create(:user, id: User::IHID_USER_ID, roles: []).trusted?
  end

  test "trust_level is worked out once, until the user is reloaded" do
    user = untrusted
    assert_equal :untrusted, user.trust_level

    user.update!(roles: [:staff])
    Moderation::TrustLevel.expects(:call).never
    assert_equal :untrusted, user.trust_level

    Moderation::TrustLevel.unstub(:call)
    assert_equal :trusted, user.reload.trust_level
  end

  test "trust_level is worked out again when the moderation status changes" do
    user = untrusted
    assert user.untrusted?

    Moderation::UpdateUserStatus.(user, :approved, create(:user, roles: [:moderator]))

    assert user.trusted?
  end

  test "can_report? needs maturing or trusted and not disabled" do
    refute untrusted.can_report?
    assert maturing.can_report?
    assert trusted.can_report?
    refute trusted(moderation_status: :disabled).can_report?
  end

  test "can_enter_purgatory? needs status none and not exempt" do
    assert untrusted.can_enter_purgatory?
    refute untrusted(moderation_status: :purgatory).can_enter_purgatory?
    refute untrusted(moderation_status: :approved).can_enter_purgatory?
    refute untrusted(moderation_status: :disabled).can_enter_purgatory?
    refute create(:user, :system).can_enter_purgatory?
    refute create(:user, :ghost).can_enter_purgatory?
  end

  test "the ghost user is trusted, so reports about its posts go to a moderator" do
    ghost = create :user, :ghost

    assert ghost.trusted?
    assert_equal :review_only, ghost.moderation_flag_outcome
  end

  test "moderation_flag_outcome follows trust level" do
    assert_equal :purgatory, untrusted.moderation_flag_outcome
    assert_equal :flag_content, maturing.moderation_flag_outcome
    assert_equal :review_only, trusted.moderation_flag_outcome
  end

  test "moderation_flag_outcome ignores disabled and exempt users" do
    assert_equal :ignore, untrusted(moderation_status: :disabled).moderation_flag_outcome
    assert_equal :ignore, create(:user, :system).moderation_flag_outcome
  end

  test "moderation_decided? is true for approved and disabled" do
    assert untrusted(moderation_status: :approved).moderation_decided?
    assert untrusted(moderation_status: :disabled).moderation_decided?
    refute untrusted(moderation_status: :purgatory).moderation_decided?
    refute untrusted.moderation_decided?
  end
end

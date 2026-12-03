require "test_helper"

class User::ModerationTest < ActiveSupport::TestCase
  def untrusted(**attrs) = create(:user, roles: [], **attrs)
  def maturing(**attrs) = create(:user, roles: [], **attrs).tap { |user| user.data.update!(insiders_status: :active) }.reload
  def trusted(**attrs) = create(:user, roles: [:staff], **attrs)

  test "content_needs_checking? is true below trusted" do
    assert untrusted.content_needs_checking?
    assert maturing.content_needs_checking?
    refute trusted.content_needs_checking?
  end

  test "content_needs_checking? is false for disabled and exempt users" do
    refute untrusted(moderation_status: :disabled).content_needs_checking?
    refute create(:user, :system).content_needs_checking?
    refute create(:user, id: User::IHID_USER_ID, roles: []).content_needs_checking?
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

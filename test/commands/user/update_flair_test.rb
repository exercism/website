require 'test_helper'

class User::UpdateFlairTest < ActiveSupport::TestCase
  %i[unset ineligible eligible eligible_lifetime].each do |insiders_status|
    test "don't update flair when insiders_status is #{insiders_status}" do
      user = create(:user, insiders_status:)

      User::UpdateFlair.(user)

      assert_nil user.flair
    end
  end

  test "update flair to founder if user is founder" do
    user = create :user, :founder

    User::UpdateFlair.(user)

    assert_equal :founder, user.flair
  end

  %i[admin staff].each do |role|
    test "update flair to staff if user is #{role}" do
      user = create :user, role

      User::UpdateFlair.(user)

      assert_equal :staff, user.flair
    end
  end

  test "update flair to insider if user is active insider" do
    user = create :user, insiders_status: :active

    User::UpdateFlair.(user)

    assert_equal :insider, user.flair
  end

  test "update flair to lifetime_insider if user is lifetime insider" do
    user = create :user, insiders_status: :active_lifetime

    User::UpdateFlair.(user)

    assert_equal :lifetime_insider, user.flair
  end

  test "update flair to maintainer if user is maintainer with enough maintaining reputation" do
    user = create :user, :maintainer
    give_maintaining_reputation(user, User::UpdateFlair::MIN_MAINTAINING_REPUTATION)

    User::UpdateFlair.(user)

    assert_equal :maintainer, user.flair
  end

  test "maintainer with too little maintaining reputation gets the next flair" do
    user = create :user, :maintainer, insiders_status: :active
    give_maintaining_reputation(user, User::UpdateFlair::MIN_MAINTAINING_REPUTATION - 1)

    User::UpdateFlair.(user)

    assert_equal :insider, user.flair
  end

  test "maintainer's reputation in other categories and on single tracks doesn't count" do
    user = create :user, :maintainer
    threshold = User::UpdateFlair::MIN_MAINTAINING_REPUTATION
    create :user_reputation_period, user:, category: :any, reputation: threshold
    create :user_reputation_period, user:, category: :building, reputation: threshold
    create :user_reputation_period, user:, period: :year, category: :maintaining, reputation: threshold
    create :user_reputation_period, user:, category: :maintaining, about: :track, track_id: create(:track).id,
      reputation: threshold

    User::UpdateFlair.(user)

    assert_nil user.flair
  end

  test "update flair to moderator if user is moderator" do
    user = create :user, roles: [:moderator]

    User::UpdateFlair.(user)

    assert_equal :moderator, user.flair
  end

  test "update flair to supermentor if user is supermentor" do
    user = create :user, :supermentor

    User::UpdateFlair.(user)

    assert_equal :supermentor, user.flair
  end

  test "roles come in order: founder, staff, maintainer, supermentor, moderator" do
    user = create :user, roles: %i[founder staff maintainer moderator supermentor]
    give_maintaining_reputation(user, User::UpdateFlair::MIN_MAINTAINING_REPUTATION)
    expected = %i[founder staff maintainer supermentor moderator]

    expected.each do |flair|
      User::UpdateFlair.(user)
      assert_equal flair, user.flair

      user.update!(roles: user.roles - [flair])
    end
  end

  test "a role comes before Insiders" do
    user = create :user, :supermentor, insiders_status: :active_lifetime

    User::UpdateFlair.(user)

    assert_equal :supermentor, user.flair
  end

  test "clears the flair when the user no longer qualifies" do
    user = create :user, flair: :maintainer

    User::UpdateFlair.(user)

    assert_nil user.reload.flair
  end

  private
  def give_maintaining_reputation(user, reputation)
    create :user_reputation_period, user:, category: :maintaining, reputation:
  end
end

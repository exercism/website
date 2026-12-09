require 'test_helper'

class User::UpdateFlairTest < ActiveSupport::TestCase
  MIN = User::UpdateFlair::TOP_OSS_CONTRIBUTOR_MIN_REPUTATION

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

  test "update flair to top_oss_contributor at the maintaining reputation threshold" do
    user = create :user
    give_reputation(user, :maintaining, MIN[:maintaining])

    User::UpdateFlair.(user)

    assert_equal :top_oss_contributor, user.flair
  end

  test "update flair to top_oss_contributor at the building reputation threshold" do
    user = create :user
    give_reputation(user, :building, MIN[:building])

    User::UpdateFlair.(user)

    assert_equal :top_oss_contributor, user.flair
  end

  test "either category qualifies on its own when the other is just below" do
    maintaining_user = create :user
    give_reputation(maintaining_user, :maintaining, MIN[:maintaining])
    give_reputation(maintaining_user, :building, MIN[:building] - 1)

    building_user = create :user
    give_reputation(building_user, :maintaining, MIN[:maintaining] - 1)
    give_reputation(building_user, :building, MIN[:building])

    User::UpdateFlair.(maintaining_user)
    User::UpdateFlair.(building_user)

    assert_equal :top_oss_contributor, maintaining_user.flair
    assert_equal :top_oss_contributor, building_user.flair
  end

  test "just below both thresholds gets the next flair" do
    user = create :user, insiders_status: :active
    give_reputation(user, :maintaining, MIN[:maintaining] - 1)
    give_reputation(user, :building, MIN[:building] - 1)

    User::UpdateFlair.(user)

    assert_equal :insider, user.flair
  end

  test "the maintainer role doesn't give flair on its own" do
    user = create :user, :maintainer

    User::UpdateFlair.(user)

    assert_nil user.flair
  end

  test "only all-time, all-tracks maintaining and building reputation counts" do
    user = create :user
    threshold = MIN.values.max
    create :user_reputation_period, user:, category: :any, reputation: threshold
    create :user_reputation_period, user:, category: :authoring, reputation: threshold
    create :user_reputation_period, user:, period: :year, category: :maintaining, reputation: threshold
    create :user_reputation_period, user:, period: :year, category: :building, reputation: threshold
    create :user_reputation_period, user:, category: :building, about: :track, track_id: create(:track).id,
      reputation: threshold

    User::UpdateFlair.(user)

    assert_nil user.flair
  end

  test "update flair to moderator if user is moderator" do
    user = create :user, roles: [:moderator]

    User::UpdateFlair.(user)

    assert_equal :moderator, user.flair
  end

  test "admins without the moderator role get no moderator flair" do
    user = create :user, roles: [:admin]

    User::UpdateFlair.(user)

    assert_equal %i[staff], user.reload.flairs
  end

  test "update flair to supermentor if user is supermentor" do
    user = create :user, :supermentor

    User::UpdateFlair.(user)

    assert_equal :supermentor, user.flair
  end

  test "stores every flair, in order" do
    user = create :user, roles: %i[staff moderator supermentor], insiders_status: :active_lifetime
    give_reputation(user, :maintaining, MIN[:maintaining])

    User::UpdateFlair.(user)

    assert_equal %i[staff top_oss_contributor supermentor moderator lifetime_insider], user.reload.flairs
    assert_equal :staff, user.flair
  end

  test "founders don't also get the staff flair" do
    user = create :user, roles: %i[founder staff]

    User::UpdateFlair.(user)

    assert_equal %i[founder], user.reload.flairs
  end

  test "keeps the shown flair while the user still holds it" do
    user = create :user, :supermentor, insiders_status: :active, flair: :insider

    User::UpdateFlair.(user)

    assert_equal %i[supermentor insider], user.reload.flairs
    assert_equal :insider, user.flair
  end

  test "replaces the shown flair with the first one once the user loses it" do
    user = create :user, :supermentor, flair: :insider

    User::UpdateFlair.(user)

    assert_equal %i[supermentor], user.reload.flairs
    assert_equal :supermentor, user.flair
  end

  test "a role comes before Insiders" do
    user = create :user, :supermentor, insiders_status: :active_lifetime

    User::UpdateFlair.(user)

    assert_equal :supermentor, user.flair
  end

  test "clears the flairs when the user no longer qualifies" do
    user = create :user, flair: :top_oss_contributor, flairs: %i[top_oss_contributor]

    User::UpdateFlair.(user)

    assert_nil user.reload.flair
    assert_empty user.flairs
  end

  test "writes nothing when the flairs have not changed" do
    user = create :user, flair: :top_oss_contributor, flairs: %i[top_oss_contributor]
    give_reputation(user, :maintaining, 100)

    queries = []
    callback = ->(*, payload) { queries << payload[:sql] }
    ActiveSupport::Notifications.subscribed(callback, "sql.active_record") { User::UpdateFlair.(user) }

    assert_empty(queries.grep(/\A\s*UPDATE/i))
  end

  private
  def give_reputation(user, category, reputation)
    create :user_reputation_period, user:, category:, reputation:
  end
end

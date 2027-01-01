require "test_helper"

class Badge::NewYearsResolutionBadgeTest < ActiveSupport::TestCase
  # January 1st starts at 10:00 UTC on December 31st (in UTC+14) and ends at 12:00 UTC on January 2nd (in UTC-12).
  JANUARY_1ST_SOMEWHERE = [
    Time.utc(2019, 12, 31, 10, 0, 0),
    Time.utc(2020, 12, 31, 10, 0, 0), # Leap year
    Time.utc(2020, 1, 1, 0, 0, 0),
    Time.utc(2020, 1, 1, 12, 0, 0),
    Time.utc(2020, 1, 2, 11, 59, 59)
  ].freeze

  NOT_JANUARY_1ST_ANYWHERE = [
    Time.utc(2019, 12, 31, 9, 59, 59),
    Time.utc(2020, 12, 31, 9, 59, 59), # Leap year
    Time.utc(2020, 1, 2, 12, 0, 0),
    Time.utc(2020, 1, 3, 0, 0, 0),
    Time.utc(2020, 6, 15, 12, 0, 0)
  ].freeze

  test "attributes" do
    badge = create :new_years_resolution_badge
    assert_equal "New Year's resolution", badge.name
    assert_equal :rare, badge.rarity
    assert_equal :'new-years-resolution', badge.icon
    assert_equal "Submitted an iteration on January 1st (somewhere in the world)", badge.description
    assert badge.send_email_on_acquisition?
    assert_nil badge.notification_key
  end

  test "award_to?" do
    user = create :user
    badge = create :new_years_resolution_badge

    # No iterations
    refute badge.award_to?(user.reload)

    iteration = create(:iteration, user:)

    JANUARY_1ST_SOMEWHERE.each do |time|
      iteration.update(created_at: time)
      assert badge.award_to?(user.reload), "Expected #{time} to count"
    end

    NOT_JANUARY_1ST_ANYWHERE.each do |time|
      iteration.update(created_at: time)
      refute badge.award_to?(user.reload), "Expected #{time} not to count"
    end
  end

  test "worth_queuing?" do
    JANUARY_1ST_SOMEWHERE.each do |time|
      iteration = create :iteration, created_at: time
      assert Badges::NewYearsResolutionBadge.worth_queuing?(iteration:), "Expected #{time} to count"
    end

    NOT_JANUARY_1ST_ANYWHERE.each do |time|
      iteration = create :iteration, created_at: time
      refute Badges::NewYearsResolutionBadge.worth_queuing?(iteration:), "Expected #{time} not to count"
    end
  end
end

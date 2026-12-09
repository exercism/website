require "test_helper"

class User::ReputationPeriod::UpdateReputationTest < ActiveSupport::TestCase
  test "recalculates everything row" do
    user = create :user
    value = 3.times.sum do
      create(:user_code_contribution_reputation_token, user:).value
    end

    # Random other token
    create :user_code_contribution_reputation_token

    period = create(:user_reputation_period, :dirty, user:)

    User::ReputationPeriod::UpdateReputation.(period)

    assert_equal value, period.reload.reputation
  end

  test "deletes rows if the only token is publishing" do
    user = create :user
    create(:user_published_solution_reputation_token, user:)
    period = create(:user_reputation_period, :dirty, user:)

    User::ReputationPeriod::UpdateReputation.(period)

    assert_raises ActiveRecord::RecordNotFound do
      period.reload
    end
  end

  test "deletes rows if reputation ends at zero" do
    period = create :user_reputation_period, :dirty

    User::ReputationPeriod::UpdateReputation.(period)

    assert_raises ActiveRecord::RecordNotFound do
      period.reload
    end
  end

  test "recalculates track period correctly" do
    user = create :user
    track = create :track, slug: :js

    tokens = Array.new(3) { create :user_reputation_token, user:, track_id: track.id }

    # Create different track token
    create :user_reputation_token, user:, track_id: create(:track).id

    period = create :user_reputation_period, :dirty, user:, about: :track, track_id: track.id

    User::ReputationPeriod::UpdateReputation.(period)

    assert_equal tokens.sum(&:value), period.reload.reputation
  end

  test "recalculates time periods correctly" do
    user = create :user
    create :user_reputation_token, user:, earned_on: Date.current - 6.days
    create :user_reputation_token, user:, earned_on: Date.current - 7.days
    create :user_reputation_token, user:, earned_on: Date.current - 33.days
    create :user_reputation_token, user:, earned_on: Date.current - 364.days
    create :user_reputation_token, user:, earned_on: Date.current - 365.days

    forever_period = create :user_reputation_period, :dirty, user:, period: :forever
    year_period = create :user_reputation_period, :dirty, user:, period: :year
    month_period = create :user_reputation_period, :dirty, user:, period: :month
    weeky_period = create :user_reputation_period, :dirty, user:, period: :week

    # Process them all
    User::ReputationPeriod::Sweep.()

    assert_equal 60, forever_period.reload.reputation
    assert_equal 48, year_period.reload.reputation
    assert_equal 24, month_period.reload.reputation
    assert_equal 12, weeky_period.reload.reputation
  end

  test "recalculates categories correctly" do
    user = create :user
    create(:user_code_contribution_reputation_token, user:)
    create(:user_code_merge_reputation_token, user:)
    create(:user_exercise_author_reputation_token, user:)
    create(:user_mentored_reputation_token, user:)
    create(:user_published_solution_reputation_token, user:)

    any_period = create :user_reputation_period, :dirty, user:, category: :any
    building_period = create :user_reputation_period, :dirty, user:, category: :building
    maintaining_period = create :user_reputation_period, :dirty, user:, category: :maintaining
    authoring_period = create :user_reputation_period, :dirty, user:, category: :authoring
    mentoring_period = create :user_reputation_period, :dirty, user:, category: :mentoring

    # Process them all
    User::ReputationPeriod::Sweep.()

    assert_equal 40, any_period.reload.reputation
    assert_equal 12, building_period.reload.reputation
    assert_equal 1, maintaining_period.reload.reputation
    assert_equal 20, authoring_period.reload.reputation
    assert_equal 5, mentoring_period.reload.reputation
  end

  test "insiders_status is updated" do
    user = create :user, reputation: 0

    token = create(:user_code_contribution_reputation_token, level: :large, user:)
    period = create(:user_reputation_period, :dirty, user:, period: :month, category: :building)

    perform_enqueued_jobs do
      User::ReputationPeriod::UpdateReputation.(period)
      assert_equal :eligible, user.reload.insiders_status

      token.destroy
      period.update(dirty: true)
      User::ReputationPeriod::UpdateReputation.(period)
      assert_equal :ineligible, user.reload.insiders_status
    end
  end

  test "recalculates flair when all-time maintaining reputation crosses the top OSS contributor threshold" do
    user = create :user
    5.times { create(:user_code_review_reputation_token, user:, level: :massive) }
    period = create(:user_reputation_period, :dirty, user:, category: :maintaining, reputation: 90)

    perform_enqueued_jobs do
      User::ReputationPeriod::UpdateReputation.(period)
    end

    assert_equal 100, period.reload.reputation
    assert_equal :top_oss_contributor, user.reload.flair
  end

  test "recalculates flair when all-time building reputation crosses the top OSS contributor threshold" do
    user = create :user
    %i[massive massive large medium small tiny].each do |level|
      create(:user_code_contribution_reputation_token, user:, level:)
    end
    period = create(:user_reputation_period, :dirty, user:, category: :building, reputation: 0)

    perform_enqueued_jobs do
      User::ReputationPeriod::UpdateReputation.(period)
    end

    assert_equal 250, period.reload.reputation
    assert_equal :top_oss_contributor, user.reload.flair
  end

  test "recalculates flair when reputation drops below the top OSS contributor threshold" do
    user = create :user, flair: :top_oss_contributor
    4.times { create(:user_code_review_reputation_token, user:, level: :massive) }
    period = create(:user_reputation_period, :dirty, user:, category: :maintaining, reputation: 100)

    perform_enqueued_jobs do
      User::ReputationPeriod::UpdateReputation.(period)
    end

    assert_equal 80, period.reload.reputation
    assert_nil user.reload.flair
  end

  test "leaves flair alone when reputation stays on the same side of the threshold" do
    user = create :user
    3.times { create(:user_code_review_reputation_token, user:, level: :massive) }
    below = create(:user_reputation_period, :dirty, user:, category: :maintaining, reputation: 40)

    other_user = create :user
    6.times { create(:user_code_review_reputation_token, user: other_user, level: :massive) }
    above = create(:user_reputation_period, :dirty, user: other_user, category: :maintaining, reputation: 100)

    User::UpdateFlair.expects(:defer).never

    User::ReputationPeriod::UpdateReputation.(below)
    User::ReputationPeriod::UpdateReputation.(above)

    assert_equal 60, below.reload.reputation
    assert_equal 120, above.reload.reputation
  end

  test "leaves flair alone for other rows" do
    user = create :user
    6.times { create(:user_code_review_reputation_token, user:, level: :massive) }
    User::UpdateFlair.expects(:defer).never

    [
      create(:user_reputation_period, :dirty, user:, category: :any, reputation: 0),
      create(:user_reputation_period, :dirty, user:, period: :year, category: :maintaining, reputation: 0)
    ].each { |period| User::ReputationPeriod::UpdateReputation.(period) }
  end
end

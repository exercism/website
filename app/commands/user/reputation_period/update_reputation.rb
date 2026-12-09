class User::ReputationPeriod::UpdateReputation
  include Mandate

  queue_as :reputation

  initialize_with :period

  def call
    # The period was loaded before we recalculate it, so this is its old value.
    reputation_before = period.reputation

    if should_delete?
      period.destroy
    else
      recalculate!
    end

    User::InsidersStatus::TriggerUpdate.(period.user)
    User::UpdateFlair.defer(period.user) if crossed_top_oss_contributor_threshold?(reputation_before)
  end

  private
  # Anyone can become a top OSS contributor through their all-time
  # maintaining or building reputation. We only queue a flair update when
  # one of those rows moves from one side of its threshold to the other,
  # so most sweeps queue nothing.
  def crossed_top_oss_contributor_threshold?(reputation_before)
    return false unless period.forever? && period.about_everything?

    min = User::UpdateFlair::TOP_OSS_CONTRIBUTOR_MIN_REPUTATION[period.category.to_sym]
    return false unless min

    # recalculate! deletes the row when it drops to zero, so a missing row counts as zero.
    reputation_after = User::ReputationPeriod.where(id: period.id).pick(:reputation).to_i
    (reputation_before >= min) != (reputation_after >= min)
  end

  # If the category is all, then we need to guard against
  # the only tokens left being publishing, in which case someone
  # shouldn't appear on the leaderboard any more
  def should_delete?
    return false unless period.any_category?

    tokens = User::ReputationToken.where(user_id: period.user_id)
    tokens = filter_track!(tokens)
    tokens = filter_period!(tokens)
    tokens = tokens.where.not(category: :publishing)
    !tokens.exists? # Don't use empty? here - it's slower.
  end

  def recalculate!
    # TODO: Guard as to whether this is still valid
    tokens = User::ReputationToken.where(user_id: period.user_id)
    tokens = filter_track!(tokens)
    tokens = filter_period!(tokens)
    tokens = filter_category!(tokens)

    # Update the period row. We do this all in one SQL command
    # to avoid any race conditions caused by a new token being added.
    update_reputation_sql = tokens.select("SUM(value)").to_sql
    update_num_tokens_sql = tokens.select("COUNT(*)").to_sql

    # Use a read_committed transaction to free non-matching rows
    # and avoid deadlocks
    ActiveRecord::Base.transaction(isolation: Exercism::READ_COMMITTED) do
      User::ReputationPeriod.where(id: period.id).
        update_all(%{
          dirty = false,
          reputation = COALESCE((#{update_reputation_sql}), 0),
          num_tokens = COALESCE((#{update_num_tokens_sql}), 0)
        })
    end

    # Delete any rows that have been taken down to zero
    # Ensure we guard for {dirty: false} here in case something
    # else is making it dirty again. This saves us having to do locking.
    User::ReputationPeriod.where(id: period.id, reputation: 0, dirty: false).delete_all
  end

  def filter_track!(tokens)
    return tokens unless period.about_track?

    tokens.where(track_id: period.track_id)
  end

  def filter_period!(tokens)
    return tokens if period.forever?

    if period.year?
      # If today is 29th May 2022, have >= 30th May 2020
      tokens.where("earned_on >= ?", Date.current - 364.days)
    elsif period.month?
      tokens.where("earned_on >= ?", Date.current - 29.days)
    elsif period.week?
      tokens.where("earned_on >= ?", Date.current - 6.days)
    else
      tokens
    end
  end

  def filter_category!(tokens)
    return tokens if period.any_category?

    tokens.where(category: period.category)
  end
end

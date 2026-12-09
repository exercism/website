# A user shows one flair, beside their handle and on their profile.
# If they qualify for several, the first one below wins. Roles and the
# top OSS contributor flair come before Insiders, as nearly everyone who
# qualifies for them is also an Insider.
class User::UpdateFlair
  include Mandate

  # Anyone with this much all-time reputation in either category is a top
  # OSS contributor. Maintaining reputation comes from reviewing and merging
  # PRs and opening issues. Building reputation comes only from merged code
  # contributions. Authoring exercises earns authoring reputation, which
  # doesn't count here.
  TOP_OSS_CONTRIBUTOR_MIN_REPUTATION = {
    maintaining: 100,
    building: 250
  }.freeze

  queue_as :default

  initialize_with :user

  def call = user.update!(flair:)

  private
  memoize
  def flair
    return :founder if user.founder?
    return :staff if user.staff?
    return :top_oss_contributor if top_oss_contributor?
    return :supermentor if user.supermentor?
    return :moderator if user.moderator?
    return :lifetime_insider if user.insiders_status_active_lifetime?
    return :insider if user.insiders_status_active?

    nil
  end

  def top_oss_contributor?
    TOP_OSS_CONTRIBUTOR_MIN_REPUTATION.any? do |category, min|
      oss_reputation.fetch(category.to_s, 0) >= min
    end
  end

  # This reads the user's all-time, all-tracks maintaining and building
  # rows in one query, which the unique index on reputation periods
  # finds directly.
  memoize
  def oss_reputation
    user.reputation_periods.where(
      period: :forever,
      category: TOP_OSS_CONTRIBUTOR_MIN_REPUTATION.keys,
      about: :everything,
      track_id: 0
    ).pluck(:category, :reputation).to_h
  end
end

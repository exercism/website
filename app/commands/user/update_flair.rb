# A user shows one flair, beside their handle and on their profile.
# If they qualify for several, the first one below wins. Roles come
# before Insiders, as nearly every role holder is also an Insider.
class User::UpdateFlair
  include Mandate

  # A maintainer shows the maintainer flair once they have this much
  # maintaining reputation (reviewing and merging PRs, opening issues).
  # Until then, they show whichever flair comes next.
  MIN_MAINTAINING_REPUTATION = 50

  queue_as :default

  initialize_with :user

  def call = user.update!(flair:)

  private
  memoize
  def flair
    return :founder if user.founder?
    return :staff if user.staff?
    return :maintainer if active_maintainer?
    return :supermentor if user.supermentor?
    return :moderator if user.moderator?
    return :lifetime_insider if user.insiders_status_active_lifetime?
    return :insider if user.insiders_status_active?

    nil
  end

  def active_maintainer? = user.maintainer? && maintaining_reputation >= MIN_MAINTAINING_REPUTATION

  # This reads the user's one all-time, all-tracks maintaining row,
  # which the unique index on reputation periods finds directly.
  def maintaining_reputation
    user.reputation_periods.where(
      period: :forever,
      category: :maintaining,
      about: :everything,
      track_id: 0
    ).pick(:reputation).to_i
  end
end

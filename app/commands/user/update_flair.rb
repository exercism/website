# A user can hold several flairs, stored in order in `flairs`. Roles and the
# top OSS contributor flair come before Insiders, as nearly everyone who
# qualifies for them is also an Insider. Founders don't also get the staff
# flair, which has the same icon.
#
# `flair` is the one flair shown on the avatar. It stays as it is while the
# user still holds it, and otherwise becomes the first of `flairs`.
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

  def call = user.update!(flairs:, flair:)

  private
  memoize
  def flairs
    [
      (:founder if user.founder?),
      (:staff if user.staff? && !user.founder?),
      (:top_oss_contributor if top_oss_contributor?),
      (:supermentor if user.supermentor?),
      # Admins count as moderators for access, but only the moderator role
      # earns the flair.
      (:moderator if user.roles.include?(:moderator)),
      (:lifetime_insider if user.insiders_status_active_lifetime?),
      (:insider if user.insiders_status_active?)
    ].compact
  end

  def flair = flairs.include?(user.flair) ? user.flair : flairs.first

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

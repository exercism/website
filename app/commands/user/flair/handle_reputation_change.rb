# Called whenever a reputation row has been recalculated. Anyone can become a
# top OSS contributor through their all-time maintaining or building
# reputation, so only those rows can change someone's flair. We skip the
# others (the sweep updates up to 16 rows per token) to keep the job count low.
class User::Flair::HandleReputationChange
  include Mandate

  initialize_with :period

  def call
    return unless affects_flair?

    User::UpdateFlair.defer(period.user)
  end

  private
  def affects_flair?
    period.forever? && period.about_everything? &&
      User::UpdateFlair::TOP_OSS_CONTRIBUTOR_MIN_REPUTATION.key?(period.category.to_sym)
  end
end

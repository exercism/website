module Badges
  class NewYearsResolutionBadge < Badge
    seed "New Year's resolution",
      :rare,
      'new-years-resolution',
      "Submitted an iteration on January 1st (somewhere in the world)"

    # January 1st starts first in UTC+14 and ends last in UTC-12, so it lasts for 50 hours from midnight in UTC+14.
    def self.worth_queuing?(iteration:)
      time = iteration.created_at.utc + 14.hours
      time - time.beginning_of_year < 50.hours
    end

    def award_to?(user)
      user.iterations.
        where(<<~SQL.squish).
          iterations.created_at + INTERVAL '14 hours'
            - DATE_TRUNC('year', iterations.created_at + INTERVAL '14 hours')
            < INTERVAL '50 hours'
        SQL
        exists?
    end

    def send_email_on_acquisition? = true
  end
end

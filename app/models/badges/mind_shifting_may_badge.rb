module Badges
  class MindShiftingMayBadge < Badge
    TRACK_SLUGS = %w[ballerina pharo-smalltalk prolog red rust tcl uiua unison].freeze

    seed "Mindshifting May",
      :rare,
      'badge-mind-shifting-may',
      'Completed and published five exercises in a mindshifting language in May'

    def self.worth_queuing?(exercise:)
      return false if exercise.tutorial?

      TRACK_SLUGS.include?(exercise.track.slug)
    end

    def award_to?(user)
      user.solutions.published.joins(exercise: :track).
        where('tracks.slug': TRACK_SLUGS).
        where('
                (EXTRACT(MONTH FROM published_at) = 4 AND EXTRACT(DAY FROM published_at) = 30) OR
                (EXTRACT(MONTH FROM published_at) = 5) OR
                (EXTRACT(MONTH FROM published_at) = 6 AND EXTRACT(DAY FROM published_at) = 1)
              ').
        where.not('exercises.slug': 'hello-world').
        count >= 5
    end

    def send_email_on_acquisition? = true
  end
end

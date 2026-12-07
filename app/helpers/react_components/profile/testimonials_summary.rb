module ReactComponents
  module Profile
    class TestimonialsSummary < ReactComponent
      def initialize(user, profile)
        @user = user
        @profile = profile

        super()
      end

      def to_s
        # The cached count can be ahead of the testimonials themselves, for
        # example just after one is unpublished, so check the list itself.
        return nil if testimonials.empty?

        super("profile-testimonials-summary", {
          handle: user.handle,
          flair: user.flair,
          num_testimonials_received: num_published_testimonials,
          num_solutions_mentored:,
          num_students_helped: num_students_mentored,
          testimonials: SerializeMentorTestimonials.(testimonials),
          links: {
            all: profile.testimonials_tab? ? Exercism::Routes.testimonials_profile_path(user) : nil
          }
        })
      end

      private
      attr_reader :user, :profile

      memoize
      def testimonials = user.mentor_testimonials.published.order(id: :desc).limit(3)

      delegate :num_students_mentored,
        :num_solutions_mentored,
        :num_published_testimonials, to: :user
    end
  end
end

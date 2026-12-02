module ReactComponents
  module Student
    class MentoringSession < ReactComponent
      initialize_with :solution, :request, :discussion

      def to_s
        super(
          "student-mentoring-session",
          to_h
        )
      end

      def to_h
        {
          user_handle: student.handle,
          student_solution_uuid: solution.uuid,
          request: SerializeMentorSessionRequest.(request, student),
          discussion: discussion ? SerializeMentorDiscussionForStudent.(discussion) : nil,
          track: SerializeMentorSessionTrack.(track),
          exercise: SerializeMentorSessionExercise.(exercise),
          iterations:,
          mentor: mentor_data,
          track_objectives: user_track&.objectives.to_s,
          out_of_date: solution.out_of_date?,
          videos:,
          donation: {
            show_donation_modal:,
            previous_donor:,
            request: {
              endpoint: Exercism::Routes.current_api_payments_subscriptions_url,
              options: {
                initial_data: AssembleCurrentSubscription.(current_user)
              }
            }
          },
          links: {
            exercise: Exercism::Routes.track_exercise_mentor_discussions_url(track, exercise),
            create_mentor_request: Exercism::Routes.api_solution_mentor_requests_path(solution.uuid),
            learn_more_about_private_mentoring: Exercism::Routes.doc_path(:using, "feedback/private"),
            private_mentoring: solution.external_mentoring_request_url,
            mentoring_guide: Exercism::Routes.doc_path(:using, "feedback/guide-to-being-mentored"),
            donations_settings: Exercism::Routes.donations_settings_url,
            donate: Exercism::Routes.donate_url
          }
        }
      end

      private
      delegate :track, :exercise, to: :solution

      memoize
      def student
        solution.user
      end

      memoize
      def user_track
        UserTrack.for(student, track)
      end

      memoize
      def mentor
        discussion&.mentor
      end

      def mentor_data
        return nil unless mentor

        {
          name: mentor.name,
          handle: mentor.handle,
          flair: mentor.flair,
          bio: mentor.bio,
          languages_spoken: mentor.languages_spoken,
          avatar_url: mentor.avatar_url,
          reputation: mentor.formatted_reputation,
          num_discussions: num_discussions_with_mentor,
          pronouns:
        }
      end

      def pronouns
        mentor.pronouns.present? ? mentor.pronoun_parts : nil
      end

      def num_discussions_with_mentor
        mentor_relationship = Mentor::StudentRelationship.find_by(mentor:, student:)
        mentor_relationship&.num_discussions.to_i
      end

      def videos
        return [] if discussion

        [
          {
            url: Exercism::Routes.doc_path(:using, "feedback/guide-to-being-mentored"),
            thumb: "https://exercism-static.s3.eu-west-1.amazonaws.com/blog/tutorial-making-the-most-of-being-mentored.png",
            title: I18n.t("components.student.mentoring_session.videos.making_the_most_title"),
            date: Date.new(2021, 9, 1).iso8601
          }
        ]
      end

      def iterations
        if discussion
          comment_counts = discussion.posts.
            reorder(nil).
            group(:iteration_id, :seen_by_student).
            count
        else
          comment_counts = {}
        end

        SerializeIterations.(solution.iterations, comment_counts:)
      end

      memoize
      def previous_donor = current_user.total_donated_in_dollars.positive?

      def show_donation_modal
        return false if current_user.insider?
        return false if current_user.donated_in_last_35_days?

        num_testimonials = current_user.provided_testimonials.count
        (num_testimonials % 3).zero?
      end
    end
  end
end

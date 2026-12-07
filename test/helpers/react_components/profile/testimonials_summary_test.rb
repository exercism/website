require_relative "../react_component_test_case"

class ReactComponents::Profile::TestimonialsSummaryTest < ReactComponentTestCase
  test "renders the published testimonials" do
    user = create :user
    profile = create(:user_profile, user:)
    testimonial = create(:mentor_testimonial, :revealed, mentor: user)

    component = ReactComponents::Profile::TestimonialsSummary.new(user, profile).to_s

    assert_component component, "profile-testimonials-summary", {
      handle: user.handle,
      flair: user.flair,
      num_testimonials_received: 1,
      num_solutions_mentored: 0,
      num_students_helped: 0,
      testimonials: SerializeMentorTestimonials.(Mentor::Testimonial.where(id: testimonial.id)),
      links: { all: Exercism::Routes.testimonials_profile_path(user) }
    }
  end

  test "renders nothing when the cached count is ahead of the published testimonials" do
    user = create :user
    profile = create(:user_profile, user:)
    create(:mentor_testimonial, :revealed, mentor: user, deleted_at: Time.current)

    # Deleting a testimonial resets the cached count in a background job, so
    # until that runs the count still includes it.
    user.data.update!(cache: { "num_published_testimonials" => 1 })
    assert_equal 1, user.num_published_testimonials

    assert_nil ReactComponents::Profile::TestimonialsSummary.new(user, profile).to_s
  end
end

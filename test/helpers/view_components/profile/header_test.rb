require "test_helper"

class ViewComponents::Profile::HeaderTest < ActionView::TestCase
  test "shows the flair on the avatar and every flair after the reputation, with no track icons or flair tag" do
    user = create :user, flair: :top_oss_contributor, flairs: %i[founder top_oss_contributor]
    create(:user_profile, user:)
    create(:user_reputation_period, user:, period: :forever, about: :track, category: :any, track_id: create(:track).id)

    html = render(ViewComponents::Profile::Header.new(user, user.profile, nil))
    assert_includes html, "c-avatar-flair"
    assert_includes html, %(data-react-id="common-flair-chip")
    assert_includes html, "&quot;flair&quot;:&quot;founder&quot;"
    assert_includes html, "&quot;flair&quot;:&quot;top_oss_contributor&quot;"
    assert html.index("&quot;founder&quot;") < html.index("&quot;top_oss_contributor&quot;")
    assert_includes html, "&quot;hover_card&quot;:true"
    refute_includes html, "c-track-icon"
    refute_includes html, "class=\"tags\""
  end

  test "shows no flair icon without a flair" do
    user = create :user, flair: nil
    create(:user_profile, user:)

    html = render(ViewComponents::Profile::Header.new(user, user.profile, nil))
    refute_includes html, "common-flair-chip"
    refute_includes html, "c-avatar-flair"
  end

  test "solutions tab" do
    user = create :user, roles: [:must_be_present]
    profile_id = create(:user_profile, user:).id

    3.times { create :practice_solution, :published, user: }
    reset_user_cache(user)
    html = render(ViewComponents::Profile::Header.new(user, User::Profile.find(profile_id), nil))
    refute_includes html, "Published Solutions"

    create(:practice_solution, :published, user:)
    reset_user_cache(user)
    html = render(ViewComponents::Profile::Header.new(user, User::Profile.find(profile_id), nil))
    assert_includes html, "Published Solutions"
  end

  test "testimonials tab" do
    user = create :user, roles: [:must_be_present]
    profile_id = create(:user_profile, user:).id

    reset_user_cache(user)
    html = render(ViewComponents::Profile::Header.new(user, User::Profile.find(profile_id), nil))
    refute_includes html, "Testimonials"

    create :mentor_testimonial, :revealed, mentor: user
    reset_user_cache(user)
    html = render(ViewComponents::Profile::Header.new(user, User::Profile.find(profile_id), nil))
    assert_includes html, "Testimonials"
  end

  test "contributions tab" do
    user = create :user, roles: [:must_be_present]
    profile_id = create(:user_profile, user:).id

    html = render(ViewComponents::Profile::Header.new(user, User::Profile.find(profile_id), nil))
    refute_includes html, "Contributions"

    create(:user_code_contribution_reputation_token, user:)
    html = render(ViewComponents::Profile::Header.new(user, User::Profile.find(profile_id), nil))
    assert_includes html, "Contributions"
  end
end

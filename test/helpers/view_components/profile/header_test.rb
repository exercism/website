require "test_helper"

class ViewComponents::Profile::HeaderTest < ActionView::TestCase
  test "shows the flair as a tag" do
    user = create :user, flair: :top_oss_contributor
    create(:user_profile, user:)

    html = render(ViewComponents::Profile::Header.new(user, user.profile, nil))
    assert_includes html, "Top OSS contributor"
    assert_includes html, "flair-top-oss-contributor"
  end

  test "shows no tag without a flair" do
    user = create :user, roles: [:staff]
    create(:user_profile, user:)

    html = render(ViewComponents::Profile::Header.new(user, user.profile, nil))
    refute_includes html, "Exercism Staff"
    refute_includes html, "class=\"tags\""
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

require_relative "../../base_test_case"

class API::Forum::Tracks::ExercisesControllerTest < API::BaseTestCase
  test "works for a signed-out request" do
    track = create :track, :random_slug
    bob = create :practice_exercise, :random_slug, track:, slug: "bob", title: "Bob"

    get api_forum_track_exercises_path(track.slug), as: :json

    assert_response :ok
    assert_equal [{ "slug" => bob.slug, "title" => "Bob", "icon_url" => bob.icon_url }], response.parsed_body["exercises"]
  end

  test "works for a user who hasn't onboarded" do
    setup_user(create(:user, :not_onboarded))
    track = create :track, :random_slug
    create :practice_exercise, :random_slug, track:, slug: "bob", title: "Bob"

    get api_forum_track_exercises_path(track.slug), headers: @headers, as: :json

    assert_response :ok
  end

  test "lists the track's available exercises by title" do
    setup_user
    track = create :track, :random_slug
    create :practice_exercise, :random_slug, track:, slug: "bob", title: "Bob"
    create :practice_exercise, :random_slug, track:, slug: "anagram", title: "Anagram"
    create :practice_exercise, :random_slug, track:, slug: "wip", status: :wip
    create :practice_exercise, :random_slug

    get api_forum_track_exercises_path(track.slug), headers: @headers, as: :json

    assert_response :ok
    assert_equal(%w[anagram bob], response.parsed_body["exercises"].map { |e| e["slug"] })
  end

  test "404s for an unknown track" do
    setup_user

    get api_forum_track_exercises_path("nope"), headers: @headers, as: :json

    assert_response :not_found
    assert_equal "track_not_found", response.parsed_body.dig("error", "type")
  end

  test "404s for an inactive track" do
    setup_user
    track = create :track, :random_slug, active: false

    get api_forum_track_exercises_path(track.slug), headers: @headers, as: :json

    assert_response :not_found
  end
end

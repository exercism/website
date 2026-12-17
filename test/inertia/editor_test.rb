require "test_helper"

class Inertia::EditorTest < ActiveSupport::TestCase
  test "uses latest iteration" do
    solution = create(:practice_solution)
    submission = create(:submission, solution:)
    create(:user_track, user: solution.user, track: solution.track)
    actual = Inertia::Editor.new(solution).props
    assert_nil actual[:iteration]

    create(:iteration, submission:)
    actual = Inertia::Editor.new(solution.reload).props
    refute_nil actual[:iteration]

    # Create an extra submission without an iteration
    create(:submission, solution:)
    actual = Inertia::Editor.new(solution.reload).props
    refute_nil actual[:iteration]
  end

  test "no tests for concept exercises" do
    track = create :track
    solution = create(:practice_solution, track:)
    create(:user_track, user: solution.user, track: solution.track)
    actual = Inertia::Editor.new(solution).props

    refute_nil actual[:panels][:tests]

    solution = create(:concept_solution, track:)
    create(:user_track, user: solution.user, track: solution.track)
    actual = Inertia::Editor.new(solution).props

    assert_nil actual[:panels][:tests]
  end

  test "no deep_dive_video without video" do
    solution = create(:concept_solution)
    solution.exercise.stubs(deep_dive_youtube_id: nil)
    create(:user_track, user: solution.user, track: solution.track)

    actual = Inertia::Editor.new(solution).props

    refute actual[:show_deep_dive_video]
  end

  test "show deep_dive_video if id is present" do
    solution = create(:concept_solution)
    solution.exercise.stubs(deep_dive_youtube_id: SecureRandom.uuid)
    create(:user_track, user: solution.user, track: solution.track)

    actual = Inertia::Editor.new(solution).props

    assert actual[:show_deep_dive_video]
  end

  test "hide deep_dive_video not first iteration" do
    solution = create(:concept_solution)
    solution.exercise.stubs(deep_dive_youtube_id: SecureRandom.uuid)
    create(:user_track, user: solution.user, track: solution.track)
    create(:iteration, solution:)

    actual = Inertia::Editor.new(solution).props
    refute actual[:show_deep_dive_video]
  end

  test "hide deep_dive_video if viewed" do
    youtube_id = SecureRandom.uuid

    solution = create(:concept_solution)
    solution.exercise.stubs(deep_dive_youtube_id: youtube_id)
    create(:user_track, user: solution.user, track: solution.track)
    create :user_watched_video, user: solution.user, video_provider: :youtube, video_id: youtube_id

    actual = Inertia::Editor.new(solution).props
    refute actual[:show_deep_dive_video]
  end

  test "passes the user's vimrc" do
    solution = create(:practice_solution)
    solution.user.update!(vimrc: "nnoremap - <C-B>")
    create(:user_track, user: solution.user, track: solution.track)

    actual = Inertia::Editor.new(solution).props

    assert_equal "nnoremap - <C-B>", actual[:vimrc]
    assert_equal Exercism::Routes.api_settings_url, actual[:links][:update_settings]
  end
end

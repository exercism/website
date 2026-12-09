require_relative '../base_test_case'

class API::Exercises::MakersControllerTest < API::BaseTestCase
  test "index returns the exercise's makers" do
    exercise = create :practice_exercise

    get api_track_exercise_makers_path(exercise.track, exercise), as: :json

    assert_response :ok
  end

  test "index 404s for a wip exercise" do
    exercise = create :practice_exercise, status: :wip

    get api_track_exercise_makers_path(exercise.track, exercise), as: :json

    assert_response :not_found
    assert_equal "exercise_not_found", response.parsed_body.dig("error", "type")
  end

  test "index returns the makers of a wip exercise to maintainers who joined the track" do
    setup_user(create(:user, :maintainer))
    exercise = create :practice_exercise, status: :wip
    create :user_track, user: @current_user, track: exercise.track

    get api_track_exercise_makers_path(exercise.track, exercise), headers: @headers, as: :json

    assert_response :ok
  end
end

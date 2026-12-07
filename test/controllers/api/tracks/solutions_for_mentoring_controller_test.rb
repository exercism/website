require_relative '../base_test_case'

class API::Tracks::SolutionsForMentoringControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_track_solutions_for_mentoring_index_path, args: 1, method: :get

  test "index returns no solutions for a track the user has not joined" do
    setup_user
    track = create :track

    get api_track_solutions_for_mentoring_index_path(track.slug), headers: @headers, as: :json

    assert_response :ok
    assert_empty JSON.parse(response.body)["results"]
  end
end

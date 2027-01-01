require_relative '../base_test_case'

class API::Concepts::MakersControllerTest < API::BaseTestCase
  test "index returns the concept's makers" do
    concept = create :concept

    get api_track_concept_makers_path(concept.track, concept), as: :json

    assert_response :ok
  end

  test "index 404s for a wip concept" do
    concept = create :concept, status: :wip

    get api_track_concept_makers_path(concept.track, concept), as: :json

    assert_response :not_found
  end

  test "index returns the makers of a wip concept to maintainers who joined the track" do
    setup_user(create(:user, :maintainer))
    concept = create :concept, status: :wip
    create :user_track, user: @current_user, track: concept.track

    get api_track_concept_makers_path(concept.track, concept), headers: @headers, as: :json

    assert_response :ok
  end
end

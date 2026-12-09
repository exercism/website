require_relative './base_test_case'

module API
  class CommunitySolutionsStarsControllerTest < API::BaseTestCase
    guard_incorrect_token! :api_track_exercise_community_solution_star_path, args: 3, method: :post
    guard_incorrect_token! :api_track_exercise_community_solution_star_path, args: 3, method: :delete

    test "create 404s for a solution to a wip exercise" do
      setup_user
      exercise = create :practice_exercise, status: :wip
      solution = create(:practice_solution, :published, exercise:)

      post api_track_exercise_community_solution_star_path(
        solution.track, solution.exercise, solution.user.handle
      ), headers: @headers, as: :json

      assert_response :not_found
      assert_equal "exercise_not_found", response.parsed_body.dig("error", "type")
      assert_equal 0, solution.reload.num_stars
    end

    ##########
    # Create #
    ##########
    test "create stars solution" do
      setup_user
      solution = create :practice_solution, :published

      post api_track_exercise_community_solution_star_path(
        solution.track, solution.exercise, solution.user.handle
      ), headers: @headers, as: :json

      assert_response :ok
      assert_equal(
        {
          "star" => {
            "num_stars" => 1,
            "is_starred" => true
          }
        },
        JSON.parse(response.body)
      )
    end

    test "create uses Solution::Star::Create" do
      setup_user
      solution = create :practice_solution, :published

      Solution::Star::Create.expects(:call).with(solution, @current_user)

      post api_track_exercise_community_solution_star_path(
        solution.track, solution.exercise, solution.user.handle
      ), headers: @headers, as: :json

      assert_response :ok
    end

    ###########
    # Destroy #
    ###########
    test "destroy unstars solution" do
      setup_user
      solution = create :practice_solution, :published
      create :solution_star, solution:, user: @current_user
      assert_equal 1, solution.stars.count

      delete api_track_exercise_community_solution_star_path(
        solution.track, solution.exercise, solution.user.handle
      ), headers: @headers, as: :json

      assert_response :ok
      assert_equal(
        {
          "star" => {
            "num_stars" => 0,
            "is_starred" => false
          }
        },
        JSON.parse(response.body)
      )
    end

    test "destroy uses Solution::Star::Destroy" do
      setup_user
      solution = create :practice_solution, :published
      create :solution_star, solution:, user: @current_user

      Solution::Star::Destroy.expects(:call).with(solution, @current_user)

      delete api_track_exercise_community_solution_star_path(
        solution.track, solution.exercise, solution.user.handle
      ), headers: @headers, as: :json

      assert_response :ok
    end
  end
end

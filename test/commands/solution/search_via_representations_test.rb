require "test_helper"

class Solution::SearchViaRepresentationsTest < ActiveSupport::TestCase
  test "returns one solution for each exercise representation" do
    ruby = create :track, title: "Ruby"

    exercise = create :practice_exercise, track: ruby
    exercise_representation_1 = create(:exercise_representation, exercise:)
    exercise_representation_2 = create(:exercise_representation, exercise:)

    solution_1 = create :concept_solution, exercise:, published_at: 2.days.ago,
      git_important_files_hash: exercise.git_important_files_hash,
      published_iteration_head_tests_status: :passed,
      published_exercise_representation: exercise_representation_1
    submission = create :submission, solution: solution_1, tests_status: :passed
    create :submission_representation, submission:, ast: exercise_representation_1.ast
    create(:iteration, solution: solution_1, submission:)

    solution_2 = create :concept_solution, exercise:, published_at: 2.days.ago,
      git_important_files_hash: exercise.git_important_files_hash,
      published_iteration_head_tests_status: :passed,
      published_exercise_representation: exercise_representation_1
    submission = create :submission, solution: solution_2, tests_status: :passed
    create :submission_representation, submission:, ast: exercise_representation_1.ast
    create(:iteration, solution: solution_2, submission:)

    solution_3 = create :concept_solution, exercise:, published_at: 2.days.ago,
      git_important_files_hash: exercise.git_important_files_hash,
      published_iteration_head_tests_status: :passed,
      published_exercise_representation: exercise_representation_2
    submission = create :submission, solution: solution_3, tests_status: :passed
    create :submission_representation, submission:, ast: exercise_representation_2.ast
    create(:iteration, solution: solution_3, submission:)

    perform_enqueued_jobs do
      Exercise::Representation::Recache.(exercise_representation_1)
      Exercise::Representation::Recache.(exercise_representation_2)
    end

    # Verify that solution_2, which has the same representation as solution_1, is _not_ included
    assert_equal [solution_1, solution_3], Solution::SearchViaRepresentations.(exercise, page: 1, per: 24, order: :most_popular)
  end

  test "only returns solutions of specified exercise" do
    user = create :user
    ruby = create :track, title: "Ruby"

    exercise = create :concept_exercise, track: ruby
    exercise_representation = create(:exercise_representation, exercise:)
    solution = create :concept_solution, exercise:, published_at: 2.days.ago, user:,
      git_important_files_hash: exercise.git_important_files_hash,
      published_iteration_head_tests_status: :passed,
      published_exercise_representation: exercise_representation
    submission = create :submission, solution:, tests_status: :passed
    create :submission_representation, submission:, ast: exercise_representation.ast
    create(:iteration, solution:, submission:)

    other_exercise = create :practice_exercise, track: ruby
    other_exercise_representation = create(:exercise_representation, exercise: other_exercise)
    other_solution = create :concept_solution, exercise: other_exercise, published_at: 2.days.ago, user:,
      git_important_files_hash: other_exercise.git_important_files_hash,
      published_iteration_head_tests_status: :passed,
      published_exercise_representation: other_exercise_representation
    other_submission = create :submission, solution: other_solution, tests_status: :failed
    create :submission_representation, submission: other_submission, ast: other_exercise_representation.ast
    create :iteration, solution: other_solution, submission: other_submission

    perform_enqueued_jobs do
      Exercise::Representation::Recache.(exercise_representation)
      Exercise::Representation::Recache.(other_exercise_representation)
    end

    assert_equal [solution], Solution::SearchViaRepresentations.(exercise, page: 1, per: 24, order: :most_popular)
    assert_equal [other_solution], Solution::SearchViaRepresentations.(other_exercise, page: 1, per: 24, order: :most_popular)
  end

  test "pagination" do
    exercise = create :practice_exercise
    exercise_representation_1 = create(:exercise_representation, exercise:)
    exercise_representation_2 = create(:exercise_representation, exercise:)

    solution_1 = create :concept_solution, exercise:, published_at: 2.days.ago,
      git_important_files_hash: exercise.git_important_files_hash,
      published_iteration_head_tests_status: :passed,
      published_exercise_representation: exercise_representation_1
    submission = create :submission, solution: solution_1, tests_status: :passed
    create :submission_representation, submission:, ast: exercise_representation_1.ast
    create :submission_file, submission:, filename: "main.rb", content: "def my_main; end"
    create(:iteration, solution: solution_1, submission:)

    solution_2 = create :concept_solution, exercise:, published_at: 2.days.ago,
      git_important_files_hash: exercise.git_important_files_hash,
      published_iteration_head_tests_status: :passed,
      published_exercise_representation: exercise_representation_2
    submission = create :submission, solution: solution_2, tests_status: :passed
    create :submission_representation, submission:, ast: exercise_representation_2.ast
    create :submission_file, submission:, filename: "main.rb", content: "def your_main; end"
    create(:iteration, solution: solution_2, submission:)

    perform_enqueued_jobs do
      Exercise::Representation::Recache.(exercise_representation_1)
      Exercise::Representation::Recache.(exercise_representation_2)
    end

    assert_equal [solution_1], Solution::SearchViaRepresentations.(exercise, page: 1, per: 1, order: :most_popular)
    assert_equal [solution_2], Solution::SearchViaRepresentations.(exercise, page: 2, per: 1, order: :most_popular)
  end

  test "doesn't include nil records" do
    exercise = create :practice_exercise

    solution = create :concept_solution, exercise:, published_at: 2.days.ago
    create(:exercise_representation, exercise:, num_published_solutions: 1, prestigious_solution: solution)

    # Add a second without a prestigious solution
    create(:exercise_representation, exercise:, num_published_solutions: 2)

    assert_equal [solution], Solution::SearchViaRepresentations.(exercise, page: 1, per: 24, order: :most_popular)
  end

  test "sort: most popular" do
    exercise = create :practice_exercise

    solution_1 = create :concept_solution, exercise:, published_at: 2.days.ago
    solution_2 = create :concept_solution, exercise:, published_at: 2.days.ago
    create(:exercise_representation, exercise:, num_published_solutions: 1, prestigious_solution: solution_1)
    create(:exercise_representation, exercise:, num_published_solutions: 2, prestigious_solution: solution_2)

    assert_equal [solution_2, solution_1], Solution::SearchViaRepresentations.(exercise, page: 1, per: 24, order: :most_popular)
  end

  test "sort: oldest" do
    exercise = create :practice_exercise

    solution_1 = create(:concept_solution, exercise:)
    solution_2 = create(:concept_solution, exercise:)
    create(:exercise_representation, exercise:, num_published_solutions: 1, prestigious_solution: solution_1)
    create(:exercise_representation, exercise:, num_published_solutions: 1, prestigious_solution: solution_2)

    assert_equal [solution_1, solution_2], Solution::SearchViaRepresentations.(exercise, page: 1, per: 24, order: :oldest)
  end

  test "sort: newest" do
    exercise = create :practice_exercise

    solution_1 = create(:concept_solution, exercise:)
    solution_2 = create(:concept_solution, exercise:)
    create(:exercise_representation, exercise:, num_published_solutions: 1, prestigious_solution: solution_1)
    create(:exercise_representation, exercise:, num_published_solutions: 1, prestigious_solution: solution_2)

    assert_equal [solution_2, solution_1], Solution::SearchViaRepresentations.(exercise, page: 1, per: 24, order: :newest)
  end

  test "sort: num_loc" do
    exercise = create :practice_exercise

    solution_1 = create :concept_solution, exercise:, num_loc: 5
    solution_2 = create :concept_solution, exercise:, num_loc: 2
    solution_3 = create :concept_solution, exercise:, num_loc: 7
    create(:exercise_representation, exercise:, num_published_solutions: 1, prestigious_solution: solution_1)
    create(:exercise_representation, exercise:, num_published_solutions: 1, prestigious_solution: solution_2)
    create(:exercise_representation, exercise:, num_published_solutions: 1, prestigious_solution: solution_3)

    assert_equal [solution_2, solution_1, solution_3].map(&:id),
      Solution::SearchViaRepresentations.(exercise, page: 1, per: 24, order: :fewest_loc).map(&:id)
  end

  test "sort: highest_reputation" do
    exercise = create :practice_exercise

    solution_1 = create :concept_solution, exercise:, user: create(:user, reputation: 5)
    solution_2 = create :concept_solution, exercise:, user: create(:user, reputation: 3)
    solution_3 = create :concept_solution, exercise:, user: create(:user, reputation: 7)
    create(:exercise_representation, exercise:, num_published_solutions: 1, prestigious_solution: solution_1)
    create(:exercise_representation, exercise:, num_published_solutions: 1, prestigious_solution: solution_2)
    create(:exercise_representation, exercise:, num_published_solutions: 1, prestigious_solution: solution_3)

    assert_equal [solution_3, solution_1, solution_2].map(&:id),
      Solution::SearchViaRepresentations.(exercise, page: 1, per: 24, order: :highest_reputation).map(&:id)
  end

  private
  def create_solution(exercise:, representation: nil, num_loc: nil)
    solution = create(:concept_solution, :published, exercise:,
      published_iteration_head_tests_status: :passed,
      published_exercise_representation: representation,
      num_loc:)
    submission = create :submission, solution:, tests_status: :passed
    create :submission_representation, submission:, ast: representation.ast
    create(:submission_file, submission:)
    create(:iteration, solution:, submission:)

    solution
  end
end

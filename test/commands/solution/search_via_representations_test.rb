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
    [solution_1, solution_2, solution_3].each { |solution| create_featured_representation(exercise, solution) }

    assert_equal [solution_2, solution_1, solution_3].map(&:id),
      Solution::SearchViaRepresentations.(exercise, page: 1, per: 24, order: :fewest_loc).map(&:id)
  end

  test "sort: num_loc breaks ties by representation id and puts missing line counts last" do
    exercise = create :practice_exercise

    unknown = create :concept_solution, exercise:, num_loc: nil
    tied_1 = create :concept_solution, exercise:, num_loc: 4
    tied_2 = create :concept_solution, exercise:, num_loc: 4
    fewest = create :concept_solution, exercise:, num_loc: 1
    # Created out of order, so the id tie-breaker is what orders the two 4s.
    [unknown, tied_2, tied_1, fewest].each { |solution| create_featured_representation(exercise, solution) }

    expected = [fewest, tied_2, tied_1, unknown].map(&:id)
    assert_equal expected, Solution::SearchViaRepresentations.(exercise, order: :fewest_loc).map(&:id)

    # Pagination walks the same order without repeating or skipping anything.
    paged = (1..4).flat_map { |page| Solution::SearchViaRepresentations.(exercise, page:, per: 1, order: :fewest_loc).map(&:id) }
    assert_equal expected, paged
  end

  test "sort: highest_reputation" do
    exercise = create :practice_exercise

    solution_1 = create :concept_solution, exercise:, published_at: 2.days.ago
    solution_2 = create :concept_solution, exercise:, published_at: 2.days.ago
    solution_3 = create :concept_solution, exercise:, published_at: 2.days.ago
    create_featured_representation(exercise, solution_1, author_track_reputation: 5)
    create_featured_representation(exercise, solution_2, author_track_reputation: 3)
    create_featured_representation(exercise, solution_3, author_track_reputation: 7)

    assert_equal [solution_3, solution_1, solution_2].map(&:id),
      Solution::SearchViaRepresentations.(exercise, page: 1, per: 24, order: :highest_reputation).map(&:id)
  end

  test "sort: highest_reputation uses track reputation, breaks ties by representation id and puts NULL last" do
    exercise = create :practice_exercise

    unknown = create :concept_solution, exercise:, user: create(:user, reputation: 1000)
    tied_1 = create :concept_solution, exercise:, published_at: 2.days.ago
    tied_2 = create :concept_solution, exercise:, published_at: 2.days.ago
    top = create :concept_solution, exercise:, user: create(:user, reputation: 0)
    create_featured_representation(exercise, unknown, author_track_reputation: nil)
    create_featured_representation(exercise, tied_2, author_track_reputation: 10)
    create_featured_representation(exercise, tied_1, author_track_reputation: 10)
    create_featured_representation(exercise, top, author_track_reputation: 50)

    expected = [top, tied_2, tied_1, unknown].map(&:id)
    assert_equal expected, Solution::SearchViaRepresentations.(exercise, order: :highest_reputation).map(&:id)

    paged = (1..4).flat_map { |page| Solution::SearchViaRepresentations.(exercise, page:, per: 1, order: :highest_reputation).map(&:id) }
    assert_equal expected, paged
  end

  test "sort: stored values follow Recache" do
    exercise = create :practice_exercise
    track = exercise.track
    low = create(:exercise_representation, exercise:)
    high = create(:exercise_representation, exercise:)

    low_solution = create_search_solution(exercise, create(:user), low, num_loc: 9)
    high_solution = create_search_solution(exercise, create(:user), high, num_loc: 3)
    create(:user_track, user: low_solution.user, track:)
    create(:user_track, user: high_solution.user, track:)
    create :user_arbitrary_reputation_token, user: low_solution.user, track:, params: { arbitrary_value: 5, arbitrary_reason: "" }
    create :user_arbitrary_reputation_token, user: high_solution.user, track:, params: { arbitrary_value: 40, arbitrary_reason: "" }

    perform_enqueued_jobs do
      Exercise::Representation::Recache.(low)
      Exercise::Representation::Recache.(high)
    end

    assert_equal [high_solution, low_solution].map(&:id), Solution::SearchViaRepresentations.(exercise, order: :fewest_loc).map(&:id)
    assert_equal [high_solution, low_solution].map(&:id),
      Solution::SearchViaRepresentations.(exercise, order: :highest_reputation).map(&:id)
  end

  test "criteria: finds solutions by author handle prefix, ignoring case" do
    exercise = create :practice_exercise
    author = create :user, handle: "Alice-Smith"
    other = create :user, handle: "bob"
    solution = create_search_solution(exercise, author)
    create_search_solution(exercise, other)

    %w[ali ALI aLiCe-sm alice-smith].each do |term|
      assert_equal [solution], Solution::SearchViaRepresentations.(exercise, criteria: term), term
    end
    assert_equal [solution], Solution::SearchViaRepresentations.(exercise, criteria: "  ali  ")
  end

  test "criteria: matches the start of the handle only" do
    exercise = create :practice_exercise
    create_search_solution(exercise, create(:user, handle: "xxalicexx"))
    create_search_solution(exercise, create(:user, handle: "malice"))

    assert_empty Solution::SearchViaRepresentations.(exercise, criteria: "ali")
  end

  test "criteria: treats wildcards literally" do
    exercise = create :practice_exercise
    create_search_solution(exercise, create(:user, handle: "abcd"))

    assert_empty Solution::SearchViaRepresentations.(exercise, criteria: "a%c")
    assert_empty Solution::SearchViaRepresentations.(exercise, criteria: "a_c")
  end

  test "criteria: under 3 characters does not filter" do
    exercise = create :practice_exercise
    solution_1 = create_search_solution(exercise, create(:user, handle: "alice"))
    solution_2 = create_search_solution(exercise, create(:user, handle: "bob"))
    solution_1.published_exercise_representation.update!(prestigious_solution: solution_1)
    solution_2.published_exercise_representation.update!(prestigious_solution: solution_2)

    assert_equal [solution_1.id, solution_2.id].sort, Solution::SearchViaRepresentations.(exercise, criteria: "al").map(&:id).sort
    assert_equal [solution_1.id, solution_2.id].sort, Solution::SearchViaRepresentations.(exercise, criteria: "  a ").map(&:id).sort
    assert_equal [solution_1.id, solution_2.id].sort, Solution::SearchViaRepresentations.(exercise, criteria: "").map(&:id).sort
  end

  test "criteria: shows the matching user's solution, not the featured one" do
    exercise = create :practice_exercise
    representation = create(:exercise_representation, exercise:)
    featured = create_search_solution(exercise, create(:user, handle: "famous"), representation)
    matching = create_search_solution(exercise, create(:user, handle: "obscure"), representation)
    representation.update!(prestigious_solution: featured, oldest_solution: featured, num_published_solutions: 2)

    assert_equal [matching], Solution::SearchViaRepresentations.(exercise, criteria: "obs")
    assert_equal [featured], Solution::SearchViaRepresentations.(exercise, criteria: "fam")
  end

  test "criteria: shows the oldest matching solution when several users match" do
    exercise = create :practice_exercise
    representation = create(:exercise_representation, exercise:)
    older = create_search_solution(exercise, create(:user, handle: "sam-two"), representation)
    newer = create_search_solution(exercise, create(:user, handle: "sam-one"), representation)

    assert_operator older.id, :<, newer.id
    assert_equal [older], Solution::SearchViaRepresentations.(exercise, criteria: "sam")
  end

  test "criteria: ignores unpublished solutions and other exercises" do
    exercise = create :practice_exercise
    author = create :user, handle: "carol"
    solution = create_search_solution(exercise, author)
    unpublished = create_search_solution(exercise, create(:user, handle: "carol-2"))
    unpublished.update_columns(status: Solution.statuses[:iterated])
    create_search_solution(create(:practice_exercise, track: exercise.track), author)

    assert_equal [solution], Solution::SearchViaRepresentations.(exercise, criteria: "car")
  end

  test "criteria: applies every sort to the matching solutions" do
    exercise = create :practice_exercise
    popular = create(:exercise_representation, exercise:, num_published_solutions: 9)
    quiet = create(:exercise_representation, exercise:, num_published_solutions: 1)
    third = create(:exercise_representation, exercise:, num_published_solutions: 5)

    solution_1 = create_search_solution(exercise, create(:user, handle: "dan-a"), quiet, num_loc: 30)
    solution_2 = create_search_solution(exercise, create(:user, handle: "dan-b"), popular, num_loc: 10)
    solution_3 = create_search_solution(exercise, create(:user, handle: "dan-c"), third, num_loc: 20)
    create_search_solution(exercise, create(:user, handle: "other"), third, num_loc: 1)
    { solution_1 => 5, solution_2 => 50, solution_3 => 20 }.each do |solution, reputation|
      create(:user_track, user: solution.user, track: exercise.track, reputation:)
    end

    search = ->(order) { Solution::SearchViaRepresentations.(exercise, criteria: "dan", order:).map(&:id) }

    assert_equal [solution_2, solution_3, solution_1].map(&:id), search.(:most_popular)
    assert_equal [solution_3, solution_2, solution_1].map(&:id), search.(:newest)
    assert_equal [solution_1, solution_2, solution_3].map(&:id), search.(:oldest)
    assert_equal [solution_2, solution_3, solution_1].map(&:id), search.(:fewest_loc)
    assert_equal [solution_2, solution_3, solution_1].map(&:id), search.(:highest_reputation)
  end

  test "criteria: highest_reputation sorts by the author's track reputation, not overall reputation" do
    exercise = create :practice_exercise
    track = exercise.track
    other_track = create :track, :random_slug

    famous_elsewhere = create :user, handle: "gus-a", reputation: 500
    local_expert = create :user, handle: "gus-b", reputation: 5
    newcomer = create :user, handle: "gus-c", reputation: 900
    create(:user_track, user: famous_elsewhere, track:)
    create(:user_track, user: local_expert, track:)
    create(:user_track, user: famous_elsewhere, track: other_track)
    create :user_arbitrary_reputation_token, user: famous_elsewhere, track:, params: { arbitrary_value: 2, arbitrary_reason: "" }
    create :user_arbitrary_reputation_token, user: famous_elsewhere, track: other_track,
      params: { arbitrary_value: 400, arbitrary_reason: "" }
    create :user_arbitrary_reputation_token, user: local_expert, track:, params: { arbitrary_value: 20, arbitrary_reason: "" }

    solution_1 = create_search_solution(exercise, famous_elsewhere)
    solution_2 = create_search_solution(exercise, local_expert)
    solution_3 = create_search_solution(exercise, newcomer)

    # newcomer has no user_tracks row, so scores 0 and comes last.
    assert_equal [solution_2, solution_1, solution_3].map(&:id),
      Solution::SearchViaRepresentations.(exercise, criteria: "gus", order: :highest_reputation).map(&:id)
  end

  test "criteria: paginates and counts" do
    exercise = create :practice_exercise
    solutions = Array.new(3) { |i| create_search_solution(exercise, create(:user, handle: "erin-#{i}")) }
    create_search_solution(exercise, create(:user, handle: "frank"))

    page_1 = Solution::SearchViaRepresentations.(exercise, criteria: "erin", page: 1, per: 2, order: :oldest)
    page_2 = Solution::SearchViaRepresentations.(exercise, criteria: "erin", page: 2, per: 2, order: :oldest)

    assert_equal solutions.first(2).map(&:id), page_1.map(&:id)
    assert_equal [solutions.last.id], page_2.map(&:id)
    assert_equal 3, page_1.total_count
    assert_equal 2, page_1.total_pages
  end

  private
  def create_featured_representation(exercise, solution, author_track_reputation: nil)
    create(:exercise_representation, exercise:, num_published_solutions: 1,
      prestigious_solution: solution,
      prestigious_solution_num_loc: solution.num_loc,
      prestigious_solution_author_track_reputation: author_track_reputation)
  end

  def create_search_solution(exercise, user, representation = nil, num_loc: nil)
    representation ||= create(:exercise_representation, exercise:, num_published_solutions: 1)
    create(:concept_solution, :published, exercise:, user:, num_loc:,
      published_exercise_representation: representation)
  end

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

require "test_helper"

class Solution::SearchUserSolutionsTest < ActiveSupport::TestCase
  test "no options returns everything" do
    user = create :user
    solution_1 = create :concept_solution, user:, num_stars: 1
    solution_2 = create :practice_solution, user:, num_stars: 2

    # Someone else's solution
    create :concept_solution

    assert_equal [solution_2, solution_1], Solution::SearchUserSolutions.(user)
  end

  test "filter: criteria" do
    user = create :user
    javascript = create :track, title: "JavaScript", slug: "javascript"
    ruby = create :track, title: "Ruby"
    js_bob = create :concept_exercise, title: "Bob", track: javascript
    ruby_food = create :concept_exercise, title: "Food Chain", track: ruby
    ruby_bob = create :concept_exercise, title: "Bob", track: ruby

    js_bob_solution = create :practice_solution, user:, exercise: js_bob, published_at: 3.weeks.ago
    ruby_food_solution = create :concept_solution, user:, exercise: ruby_food, num_stars: 1
    ruby_bob_solution = create :concept_solution, user:, exercise: ruby_bob, num_stars: 2

    assert_equal [ruby_bob_solution, ruby_food_solution, js_bob_solution], Solution::SearchUserSolutions.(user)
    assert_equal [ruby_bob_solution, ruby_food_solution, js_bob_solution], Solution::SearchUserSolutions.(user, criteria: " ")
    assert_equal [ruby_bob_solution, ruby_food_solution], Solution::SearchUserSolutions.(user, criteria: "ru")
    assert_equal [ruby_bob_solution, js_bob_solution], Solution::SearchUserSolutions.(user, criteria: "bo")
    assert_equal [ruby_bob_solution], Solution::SearchUserSolutions.(user, criteria: "ru bo")
    assert_equal [ruby_food_solution], Solution::SearchUserSolutions.(user, criteria: "r ch fo")
    assert_equal [ruby_food_solution], Solution::SearchUserSolutions.(user, criteria: "FOOD")
  end

  test "filter: criteria matches translated exercise titles" do
    user = create :user
    track = create :track, title: "Ruby"
    prime_factors = create(:practice_exercise, title: "Prime Factors", slug: "prime-factors", track:)
    leap = create(:practice_exercise, title: "Leap", slug: "leap", track:)
    prime_factors_solution = create :practice_solution, user:, exercise: prime_factors, num_stars: 2
    leap_solution = create :practice_solution, user:, exercise: leap, num_stars: 1

    with_published_translations({}) do
      publish_translated_metadata!(:hu, track.translation_metadata_repo_name, {
        "exercise:prime-factors:name" => "Prímtényezők",
        "exercise:leap:name" => "Szökőév"
      })

      I18n.with_locale(:hu) do
        assert_equal [prime_factors_solution], Solution::SearchUserSolutions.(user, criteria: "tényező")
        assert_equal [prime_factors_solution], Solution::SearchUserSolutions.(user, criteria: "PRÍM")
        assert_equal [prime_factors_solution], Solution::SearchUserSolutions.(user, criteria: "factor")
        assert_equal [leap_solution], Solution::SearchUserSolutions.(user, criteria: "szökő ruby")
        assert_equal [prime_factors_solution, leap_solution], Solution::SearchUserSolutions.(user, criteria: "ruby")
        assert_empty Solution::SearchUserSolutions.(user, criteria: "tényező leap")
      end

      assert_empty Solution::SearchUserSolutions.(user, criteria: "tényező")
    end
  end

  test "filter: track_slug" do
    user = create :user
    javascript = create :track, title: "JavaScript", slug: "javascript"
    ruby = create :track, title: "Ruby", slug: "ruby"
    elixir = create :track, title: "Elixir", slug: 'elixir'
    common_lisp = create :track, title: "Common Lisp", slug: 'common-lisp'
    ruby_exercise = create :practice_exercise, track: ruby
    js_exercise = create :practice_exercise, track: javascript
    elixir_exercise = create :practice_exercise, track: elixir
    common_lisp_exercise = create :practice_exercise, track: common_lisp

    ruby_solution = create :practice_solution, user:, exercise: ruby_exercise, published_at: 3.weeks.ago
    js_solution = create :practice_solution, user:, exercise: js_exercise, num_stars: 1
    elixir_solution = create :practice_solution, user:, exercise: elixir_exercise, num_stars: 2
    common_lisp_solution = create :practice_solution, user:, exercise: common_lisp_exercise, num_stars: 3

    assert_equal [common_lisp_solution, elixir_solution, js_solution, ruby_solution], Solution::SearchUserSolutions.(user)
    assert_equal [js_solution, ruby_solution], Solution::SearchUserSolutions.(user, track_slug: %i[ruby javascript])
    assert_equal [ruby_solution], Solution::SearchUserSolutions.(user, track_slug: "ruby")
    assert_equal [common_lisp_solution], Solution::SearchUserSolutions.(user, track_slug: "common-lisp")
  end

  test "filter: status" do
    user = create :user
    published = create :practice_solution, user:, status: :published, published_at: 3.weeks.ago
    completed = create :practice_solution, user:, status: :completed, num_stars: 1
    iterated = create :concept_solution, user:, status: :iterated, num_stars: 2

    assert_equal [iterated, completed, published], Solution::SearchUserSolutions.(user, status: nil)
    assert_equal [completed, published], Solution::SearchUserSolutions.(user, status: %i[completed published])
    assert_equal [completed, published], Solution::SearchUserSolutions.(user, status: %w[completed published])
  end

  test "filter: mentoring_status" do
    user = create :user
    finished = create :concept_solution, user:, mentoring_status: :finished, num_stars: 3
    in_progress = create :concept_solution, user:, mentoring_status: :in_progress, num_stars: 5
    requested = create :concept_solution, user:, mentoring_status: :requested, num_stars: 7
    none = create :concept_solution, user:, mentoring_status: :none, num_stars: 9

    assert_equal [none, requested, in_progress, finished], Solution::SearchUserSolutions.(user, mentoring_status: nil)

    assert_equal [none], Solution::SearchUserSolutions.(user, mentoring_status: :none)
    assert_equal [none], Solution::SearchUserSolutions.(user, mentoring_status: 'none')

    assert_equal [requested], Solution::SearchUserSolutions.(user, mentoring_status: :requested)
    assert_equal [requested], Solution::SearchUserSolutions.(user, mentoring_status: 'requested')

    assert_equal [in_progress], Solution::SearchUserSolutions.(user, mentoring_status: :in_progress)
    assert_equal [in_progress], Solution::SearchUserSolutions.(user, mentoring_status: 'in_progress')

    assert_equal [finished], Solution::SearchUserSolutions.(user, mentoring_status: :finished)
    assert_equal [finished], Solution::SearchUserSolutions.(user, mentoring_status: 'finished')

    assert_equal [none, finished], Solution::SearchUserSolutions.(user, mentoring_status: [:none, 'finished'])
  end

  test "filter: tests_status" do
    user = create :user
    solution_1 = create :concept_solution, user:, published_at: Time.current, num_stars: 11
    solution_2 = create :concept_solution, user:, published_at: Time.current, num_stars: 22
    solution_3 = create :concept_solution, user:, published_at: Time.current, num_stars: 33
    submission_1 = create :submission, solution: solution_1
    submission_2 = create :submission, solution: solution_2
    submission_3 = create :submission, solution: solution_3
    solution_1.update!(published_iteration: create(:iteration, solution: solution_1, submission: submission_1))
    solution_2.update!(published_iteration: create(:iteration, solution: solution_2, submission: submission_2))
    solution_3.update!(published_iteration: create(:iteration, solution: solution_3, submission: submission_3))

    # We have to set these via the update_column so they don't get
    # overriden by all the processes that kick off
    perform_enqueued_jobs_until_empty

    submission_1.reload.update_column(:tests_status, :passed)
    submission_2.reload.update_column(:tests_status, :passed)
    submission_3.reload.update_column(:tests_status, :failed)

    # A different user
    create :concept_solution

    assert_equal [solution_3, solution_2, solution_1], Solution::SearchUserSolutions.(user, tests_status: nil)
    assert_equal [solution_2, solution_1], Solution::SearchUserSolutions.(user, tests_status: :passed)
    assert_equal [solution_2, solution_1], Solution::SearchUserSolutions.(user, tests_status: "passed")
    assert_equal [solution_3], Solution::SearchUserSolutions.(user, tests_status: :failed)
    assert_empty Solution::SearchUserSolutions.(user, tests_status: :errored)
    assert_equal [solution_3, solution_2, solution_1], Solution::SearchUserSolutions.(user, tests_status: %i[passed failed])
    assert_equal [solution_3, solution_2, solution_1], Solution::SearchUserSolutions.(user, tests_status: "passed failed")
  end

  test "filter: head_tests_status" do
    Solution::QueueHeadTestRun.stubs(:defer)

    user = create :user
    solution_1 = create :concept_solution, user:, published_iteration_head_tests_status: :passed, published_at: Time.current,
      num_stars: 11
    solution_2 = create :concept_solution, user:, published_iteration_head_tests_status: :passed, published_at: Time.current,
      num_stars: 22
    solution_3 = create :concept_solution, user:, published_iteration_head_tests_status: :errored, published_at: Time.current,
      num_stars: 33
    solution_1.update!(published_iteration: create(:iteration, solution: solution_1,
      submission: create(:submission, solution: solution_1)))
    solution_2.update!(published_iteration: create(:iteration, solution: solution_2,
      submission: create(:submission, solution: solution_2)))
    solution_3.update!(published_iteration: create(:iteration, solution: solution_3,
      submission: create(:submission, solution: solution_3)))

    # A different user
    create :concept_solution

    assert_equal [solution_3, solution_2, solution_1], Solution::SearchUserSolutions.(user, head_tests_status: nil)
    assert_equal [solution_2, solution_1], Solution::SearchUserSolutions.(user, head_tests_status: :passed)
    assert_empty Solution::SearchUserSolutions.(user, head_tests_status: :failed)
    assert_equal [solution_3], Solution::SearchUserSolutions.(user, head_tests_status: :errored)
    assert_equal [solution_3], Solution::SearchUserSolutions.(user, head_tests_status: "errored")
    assert_equal [solution_3, solution_2, solution_1],
      Solution::SearchUserSolutions.(user, head_tests_status: %i[passed errored])
    assert_equal [solution_3, solution_2, solution_1],
      Solution::SearchUserSolutions.(user, head_tests_status: "passed errored")
  end

  test "filter: sync_status" do
    user = create :user
    exercise_1 = create :concept_exercise
    exercise_2 = create :concept_exercise
    exercise_3 = create :concept_exercise
    solution_1 = create :concept_solution, user:, exercise: exercise_1,
      git_important_files_hash: exercise_1.git_important_files_hash, num_stars: 11
    solution_2 = create :concept_solution, user:, exercise: exercise_2,
      git_important_files_hash: exercise_2.git_important_files_hash, num_stars: 22
    solution_3 = create :concept_solution, user:, exercise: exercise_3,
      git_important_files_hash: 'different_hash', num_stars: 33

    # A different user
    create :concept_solution

    assert_equal [solution_3, solution_2, solution_1], Solution::SearchUserSolutions.(user, sync_status: nil)
    assert_equal [solution_2, solution_1], Solution::SearchUserSolutions.(user, sync_status: :up_to_date)
    assert_equal [solution_2, solution_1], Solution::SearchUserSolutions.(user, sync_status: "up_to_date")
    assert_equal [solution_3], Solution::SearchUserSolutions.(user, sync_status: :out_of_date)
    assert_equal [solution_3], Solution::SearchUserSolutions.(user, sync_status: "out_of_date")
  end

  test "pagination" do
    user = create :user
    solution_1 = create :concept_solution, user:, num_stars: 1
    solution_2 = create :concept_solution, user:, num_stars: 2

    assert_equal [solution_2], Solution::SearchUserSolutions.(user, page: 1, per: 1)
    assert_equal [solution_1], Solution::SearchUserSolutions.(user, page: 2, per: 1)
    assert_equal [solution_2, solution_1], Solution::SearchUserSolutions.(user, page: 1, per: 2)
    assert_empty Solution::SearchUserSolutions.(user, page: 2, per: 2)
  end

  test "pagination with invalid values" do
    user = create :user
    solution_1 = create :concept_solution, user:, num_stars: 1
    solution_2 = create :concept_solution, user:, num_stars: 2

    assert_equal [solution_2, solution_1], Solution::SearchUserSolutions.(user, page: 0, per: 0)
    assert_equal [solution_2, solution_1], Solution::SearchUserSolutions.(user, page: 'foo', per: 'bar')
  end

  test "sort most starred first" do
    user = create :user
    most_starred_solution = create :concept_solution, user:, num_stars: 10
    least_starred_solution = create :concept_solution, user:, num_stars: 4

    assert_equal [most_starred_solution, least_starred_solution], Solution::SearchUserSolutions.(user, order: :most_starred)
  end

  test "sort oldest first" do
    user = create :user
    old_solution = create :concept_solution, user:, num_stars: 1
    new_solution = create :concept_solution, user:, num_stars: 2

    assert_equal [old_solution, new_solution], Solution::SearchUserSolutions.(user, order: :oldest_first)
  end

  test "sort newest first by default" do
    user = create :user
    old_solution = create :concept_solution, user:, num_stars: 1
    new_solution = create :concept_solution, user:, num_stars: 2

    assert_equal [new_solution, old_solution], Solution::SearchUserSolutions.(user)
  end

  test "no options returns everything (more cases)" do
    user = create :user
    solution_1 = create :concept_solution, user:, num_stars: 1
    solution_2 = create :practice_solution, user:, num_stars: 2

    # Someone else's solution
    create :concept_solution

    assert_equal [solution_2, solution_1],
      Solution::SearchUserSolutions.(user, page: 1, per: 15)
  end

  test "filter: criteria (more cases)" do
    user = create :user
    javascript = create :track, title: "JavaScript", slug: "javascript"
    ruby = create :track, title: "Ruby"
    js_bob = create :concept_exercise, title: "Bob", track: javascript
    ruby_food = create :concept_exercise, title: "Food Chain", track: ruby
    ruby_bob = create :concept_exercise, title: "Bob", track: ruby

    js_bob_solution = create :practice_solution, user:, exercise: js_bob, published_at: 3.weeks.ago
    ruby_food_solution = create :concept_solution, user:, exercise: ruby_food, num_stars: 1
    ruby_bob_solution = create :concept_solution, user:, exercise: ruby_bob, num_stars: 2

    assert_equal [ruby_bob_solution, ruby_food_solution, js_bob_solution],
      Solution::SearchUserSolutions.(user, page: 1, per: 15)
    assert_equal [ruby_bob_solution, ruby_food_solution, js_bob_solution], Solution::SearchUserSolutions.(user, page: 1, per: 15, criteria: " ") # rubocop:disable Layout/LineLength
    assert_equal [ruby_bob_solution, ruby_food_solution],
      Solution::SearchUserSolutions.(user, page: 1, per: 15, criteria: "ru")
    assert_equal [ruby_bob_solution, js_bob_solution],
      Solution::SearchUserSolutions.(user, page: 1, per: 15, criteria: "bo")
    assert_equal [ruby_bob_solution].map(&:track),
      Solution::SearchUserSolutions.(user, page: 1, per: 15, criteria: "ru bo").map(&:track)
    assert_equal [ruby_food_solution],
      Solution::SearchUserSolutions.(user, page: 1, per: 15, criteria: "r ch fo")
  end

  test "filter: track_slug (more cases)" do
    user = create :user
    javascript = create :track, title: "JavaScript", slug: "javascript"
    ruby = create :track, title: "Ruby", slug: "ruby"
    elixir = create :track, title: "Elixir", slug: 'elixir'
    ruby_exercise = create :practice_exercise, track: ruby
    js_exercise = create :practice_exercise, track: javascript
    elixir_exercise = create :practice_exercise, track: elixir

    ruby_solution = create :practice_solution, user:, exercise: ruby_exercise, published_at: 3.weeks.ago
    js_solution = create :practice_solution, user:, exercise: js_exercise, num_stars: 1
    elixir_solution = create :practice_solution, user:, exercise: elixir_exercise, num_stars: 2

    assert_equal [elixir_solution, js_solution, ruby_solution],
      Solution::SearchUserSolutions.(user, page: 1, per: 15)
    assert_equal [js_solution, ruby_solution],
      Solution::SearchUserSolutions.(user, page: 1, per: 15, track_slug: %i[ruby javascript])
    assert_equal [ruby_solution], Solution::SearchUserSolutions.(user, page: 1, per: 15, track_slug: "ruby")
  end

  test "filter: status (more cases)" do
    user = create :user
    published = create :practice_solution, user:, status: :published, num_stars: 3
    completed = create :practice_solution, user:, status: :completed, num_stars: 5
    iterated = create :concept_solution, user:, status: :iterated, num_stars: 7

    assert_equal [iterated, completed, published],
      Solution::SearchUserSolutions.(user, page: 1, per: 15)
    assert_equal [iterated], Solution::SearchUserSolutions.(user, page: 1, per: 15, status: :iterated)
    assert_equal [iterated], Solution::SearchUserSolutions.(user, page: 1, per: 15, status: 'iterated')
    assert_equal [completed, published],
      Solution::SearchUserSolutions.(user, page: 1, per: 15, status: %i[completed published])
    assert_equal [completed, published],
      Solution::SearchUserSolutions.(user, page: 1, per: 15, status: %w[completed published])
    assert_equal [published], Solution::SearchUserSolutions.(user, page: 1, per: 15, status: :published)
    assert_equal [published], Solution::SearchUserSolutions.(user, page: 1, per: 15, status: 'published')
  end

  test "filter: mentoring_status (more cases)" do
    user = create :user
    finished = create :concept_solution, user:, mentoring_status: :finished, num_stars: 1
    in_progress = create :concept_solution, user:, mentoring_status: :in_progress, num_stars: 3
    requested = create :concept_solution, user:, mentoring_status: :requested, num_stars: 7
    none = create :concept_solution, user:, mentoring_status: :none, num_stars: 9

    assert_equal [none, requested, in_progress, finished],
      Solution::SearchUserSolutions.(user, page: 1, per: 15)

    assert_equal [none], Solution::SearchUserSolutions.(user, page: 1, per: 15, mentoring_status: :none)
    assert_equal [none], Solution::SearchUserSolutions.(user, page: 1, per: 15, mentoring_status: 'none')

    assert_equal [requested], Solution::SearchUserSolutions.(user, page: 1, per: 15, mentoring_status: :requested)
    assert_equal [requested], Solution::SearchUserSolutions.(user, page: 1, per: 15, mentoring_status: 'requested')

    assert_equal [in_progress], Solution::SearchUserSolutions.(user, page: 1, per: 15, mentoring_status: :in_progress)
    assert_equal [in_progress], Solution::SearchUserSolutions.(user, page: 1, per: 15, mentoring_status: 'in_progress')

    assert_equal [finished], Solution::SearchUserSolutions.(user, page: 1, per: 15, mentoring_status: :finished)
    assert_equal [finished], Solution::SearchUserSolutions.(user, page: 1, per: 15, mentoring_status: 'finished')

    assert_equal [none, finished],
      Solution::SearchUserSolutions.(user, page: 1, per: 15, mentoring_status: [:none, 'finished'])
  end

  test "filter: tests_status (more cases)" do
    user = create :user
    solution_1 = create :concept_solution, user:, published_at: Time.current, num_stars: 11
    solution_2 = create :concept_solution, user:, published_at: Time.current, num_stars: 22
    solution_3 = create :concept_solution, user:, published_at: Time.current, num_stars: 33
    submission_1 = create :submission, solution: solution_1, tests_status: :passed
    submission_2 = create :submission, solution: solution_2, tests_status: :passed
    submission_3 = create :submission, solution: solution_3, tests_status: :failed
    solution_1.update!(published_iteration: create(:iteration, solution: solution_1, submission: submission_1))
    solution_2.update!(published_iteration: create(:iteration, solution: solution_2, submission: submission_2))
    solution_3.update!(published_iteration: create(:iteration, solution: solution_3, submission: submission_3))

    # A different user
    create :concept_solution

    assert_equal [solution_3, solution_2, solution_1],
      Solution::SearchUserSolutions.(user, page: 1, per: 15)
    assert_equal [solution_2, solution_1],
      Solution::SearchUserSolutions.(user, page: 1, per: 15, mentoring_status: :none, tests_status: :passed)
    assert_equal [solution_3], Solution::SearchUserSolutions.(user, page: 1, per: 15, mentoring_status: :none, tests_status: :failed)
    assert_empty Solution::SearchUserSolutions.(user, page: 1, per: 15, mentoring_status: :none, tests_status: :errored)
    assert_equal [solution_3, solution_2, solution_1],
      Solution::SearchUserSolutions.(user, page: 1, per: 15, mentoring_status: :none, tests_status: %i[passed failed])
  end

  test "filter: head_tests_status (more cases)" do
    user = create :user
    solution_1 = create :concept_solution, user:, published_iteration_head_tests_status: :passed, published_at: Time.current,
      num_stars: 11
    solution_2 = create :concept_solution, user:, published_iteration_head_tests_status: :passed, published_at: Time.current,
      num_stars: 22
    solution_3 = create :concept_solution, user:, published_iteration_head_tests_status: :errored, published_at: Time.current,
      num_stars: 33
    solution_1.update!(published_iteration: create(:iteration, solution: solution_1,
      submission: create(:submission, solution: solution_1)))
    solution_2.update!(published_iteration: create(:iteration, solution: solution_2,
      submission: create(:submission, solution: solution_2)))
    solution_3.update!(published_iteration: create(:iteration, solution: solution_3,
      submission: create(:submission, solution: solution_3)))

    # A different user
    create :concept_solution

    assert_equal [solution_3, solution_2, solution_1],
      Solution::SearchUserSolutions.(user, page: 1, per: 15)
    assert_equal [solution_2, solution_1],
      Solution::SearchUserSolutions.(user, page: 1, per: 15, head_tests_status: :passed)
    assert_empty Solution::SearchUserSolutions.(user, page: 1, per: 15, head_tests_status: :failed)
    assert_equal [solution_3], Solution::SearchUserSolutions.(user, page: 1, per: 15, head_tests_status: :errored)
    assert_equal [solution_3, solution_2, solution_1],
      Solution::SearchUserSolutions.(user, page: 1, per: 15, head_tests_status: %i[passed errored])
  end

  test "filter: sync_status (more cases)" do
    user = create :user
    exercise_1 = create :concept_exercise
    exercise_2 = create :concept_exercise
    exercise_3 = create :concept_exercise
    solution_1 = create :concept_solution, user:, exercise: exercise_1,
      git_important_files_hash: exercise_1.git_important_files_hash, published_at: Time.current, num_stars: 11
    solution_2 = create :concept_solution, user:, exercise: exercise_2,
      git_important_files_hash: exercise_2.git_important_files_hash, published_at: Time.current, num_stars: 22
    solution_3 = create :concept_solution, user:, exercise: exercise_3, git_important_files_hash: 'different_hash',
      published_at: Time.current, num_stars: 33
    solution_1.update!(published_iteration: create(:iteration, solution: solution_1,
      submission: create(:submission, solution: solution_1)))
    solution_2.update!(published_iteration: create(:iteration, solution: solution_2,
      submission: create(:submission, solution: solution_2)))
    solution_3.update!(published_iteration: create(:iteration, solution: solution_3,
      submission: create(:submission, solution: solution_3)))

    # A different user
    create :concept_solution

    assert_equal [solution_3, solution_2, solution_1],
      Solution::SearchUserSolutions.(user, page: 1, per: 15)
    assert_equal [solution_2, solution_1],
      Solution::SearchUserSolutions.(user, page: 1, per: 15, sync_status: :up_to_date)
    assert_equal [solution_3], Solution::SearchUserSolutions.(user, page: 1, per: 15, sync_status: :out_of_date)
  end

  test "pagination (more cases)" do
    user = create :user
    solution_1 = create :concept_solution, user:, num_stars: 1
    solution_2 = create :concept_solution, user:, num_stars: 2

    assert_equal [solution_2], Solution::SearchUserSolutions.(user, page: 1, per: 1)
    assert_equal [solution_1], Solution::SearchUserSolutions.(user, page: 2, per: 1)
    assert_equal [solution_2, solution_1], Solution::SearchUserSolutions.(user, page: 1, per: 2)
    assert_empty Solution::SearchUserSolutions.(user, page: 2, per: 2)
  end

  test "sort oldest first (more cases)" do
    user = create :user
    old_solution = create :concept_solution, user:, num_stars: 1
    new_solution = create :concept_solution, user:, num_stars: 2

    assert_equal [old_solution, new_solution],
      Solution::SearchUserSolutions.(user, page: 1, per: 15, order: :oldest_first)
  end

  test "sort newest first (more cases)" do
    user = create :user
    old_solution = create :concept_solution, user:, num_stars: 1
    new_solution = create :concept_solution, user:, num_stars: 2

    assert_equal [new_solution, old_solution],
      Solution::SearchUserSolutions.(user, page: 1, per: 15, order: :newest_first)
  end

  test "sort most starred (more cases)" do
    user = create :user
    solution_1 = create :concept_solution, user:, published_at: 2.weeks.ago, num_stars: 33
    solution_2 = create :concept_solution, user:, published_at: 3.weeks.ago, num_stars: 22
    solution_3 = create :concept_solution, user:, published_at: 1.week.ago, num_stars: 11

    assert_equal [solution_1, solution_2, solution_3],
      Solution::SearchUserSolutions.(user, page: 1, per: 15, order: :most_starred)
  end

  test "sort most starred breaks ties by newest first" do
    user = create :user
    solution_1 = create :concept_solution, user:, num_stars: 0
    solution_2 = create :concept_solution, user:, num_stars: 1
    solution_3 = create :concept_solution, user:, num_stars: 0

    assert_equal [solution_2, solution_3, solution_1],
      Solution::SearchUserSolutions.(user, page: 1, per: 15, order: :most_starred)
  end

  test "sort most starred by default (more cases)" do
    user = create :user
    solution_1 = create :concept_solution, user:, published_at: 2.weeks.ago, num_stars: 33
    solution_2 = create :concept_solution, user:, published_at: 3.weeks.ago, num_stars: 22
    solution_3 = create :concept_solution, user:, published_at: 1.week.ago, num_stars: 11

    assert_equal [solution_1, solution_2, solution_3],
      Solution::SearchUserSolutions.(user, page: 1, per: 15)
  end
end

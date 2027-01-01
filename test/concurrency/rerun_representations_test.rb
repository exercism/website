require "test_helper"

return unless ConcurrencyHelpers.own_database?

# A rerun's results can arrive at the same time as each other (for example from a
# track's own representer), next to new submissions, other exercises' reruns and
# the exercise's finish.
class Submission::Representation::RerunConcurrencyTest < ActiveSupport::TestCase
  include ConcurrencyHelpers

  setup do
    @exercise = create :practice_exercise
    Submission::TestRun::Init.expects(:call).never
  end

  test "many published solutions move to the same representation" do
    old = create_representation("old", 1)
    submissions = create_submissions(24, old)

    process_concurrently(submissions.map { |submission| [submission, "new", :rerun] })
    finish!

    assert_moved submissions, "new"
    assert_cached_columns_correct
    assert_equal 0, old.reload.num_published_solutions
  end

  test "two groups move in opposite directions" do
    one = create_representation("one", 2)
    two = create_representation("two", 2)
    to_two = create_submissions(16, one)
    to_one = create_submissions(16, two)

    process_concurrently(to_two.zip(to_one).flat_map { |a, b| [[a, "two", :rerun], [b, "one", :rerun]] })
    finish!

    assert_moved to_two, "two"
    assert_moved to_one, "one"
    assert_cached_columns_correct
  end

  test "the same solution is rerun twice at once" do
    old = create_representation("old", 1)
    submissions = create_submissions(12, old)

    process_concurrently(submissions.flat_map { |submission| [[submission, "new", :rerun]] * 2 }, threads: 2)
    finish!

    assert_moved submissions, "new"
    assert_cached_columns_correct
    assert_equal 12, Submission::Representation.where(ast_digest: digest("new")).count
  end

  test "several submissions create the same representation, with feedback to carry over" do
    live = Array.new(4) { |idx| create_representation("live #{idx}", 1, :with_feedback) }
    draft = Array.new(4) do |idx|
      create_representation("draft #{idx}", 1, draft_feedback_markdown: "draft", draft_feedback_type: :actionable)
    end
    submissions = live.zip(draft).map { |pair| pair.map { |old| create_submissions(4, old) } }

    runs = submissions.flat_map.with_index do |(from_live, from_draft), idx|
      from_draft.zip(from_live).flatten.map { |submission| [submission, "new #{idx}", :rerun] }
    end
    process_concurrently(runs)
    finish!

    submissions.each.with_index do |group, idx|
      assert_moved group.flatten, "new #{idx}"
      assert_equal live[idx].feedback_author, representation("new #{idx}").feedback_author
    end
    assert_cached_columns_correct
  end

  test "a rerun at the same time as new submissions and the exercise's finish" do
    old = create_representation("old", 1, :with_feedback)
    submissions = create_submissions(16, old)
    new_submissions = create_submissions(16, nil)

    # Some of the old submissions have a normal run at the same time too
    runs = submissions.zip(new_submissions).flat_map do |submission, new_submission|
      [[submission, "new", :rerun], [submission, "new", nil], [new_submission, "new", nil], [:finish, @exercise]]
    end
    process_concurrently(runs) do |submission|
      Solution::UpdatePublishedExerciseRepresentation.(Solution.find(submission.solution_id))
    end

    # The jobs that the normal runs and the results queued
    perform_enqueued_jobs(only: ->(job) { command_name(job).match?(/Recache|FinishRerun/) })
    assert_moved submissions + new_submissions, "new"
    assert_equal old.feedback_author, representation("new").feedback_author
    assert_cached_columns_correct
    assert_equal 32, representation("new").num_published_solutions
  end

  test "several exercises at once" do
    exercises = [@exercise, create(:practice_exercise, slug: "leap")]
    submissions = exercises.map do |exercise|
      @exercise = exercise
      create_submissions(12, create_representation("old", 1))
    end

    runs = submissions.map { |group| group.map { |submission| [submission, "new", :rerun] } }.
      then { |first, second| first.zip(second).flatten(1) }
    runs += exercises.map { |exercise| [:finish, exercise] } * 4
    process_concurrently(runs.shuffle(random: Random.new(1)))
    perform_enqueued_jobs(only: ->(job) { command_name(job) == "Submission::Representation::FinishRerun" })

    exercises.zip(submissions).each do |exercise, group|
      new = Exercise::Representation.find_by!(exercise:, ast: "new", representer_version: 2)
      group.each { |submission| assert_equal new, Solution.find(submission.solution_id).published_exercise_representation }
      assert_equal 12, new.num_published_solutions
    end
    assert_cached_columns_correct
  end

  test "publishing a solution while the exercise finishes doesn't put the old representation back" do
    old = create_representation("old", 1)
    submission = create_submissions(1, old).first
    submission.solution.update_column(:published_exercise_representation_id, nil)

    # This pauses after it has read the old representation, holding its lock on
    # the solution, so that the finish has to wait for it.
    solution = Solution.find(submission.solution_id)
    reading = Queue.new
    finish_waiting = Queue.new
    solution.define_singleton_method(:update!) do |**attributes|
      reading << true
      finish_waiting.pop(timeout: 5)
      super(**attributes)
    end
    publishing = in_thread { Solution::UpdatePublishedExerciseRepresentation.(solution) }
    reading.pop

    process!(submission, "new", :rerun)
    # Jobs run with the query cache on
    finishing = in_thread { ActiveRecord::Base.cache { Submission::Representation::FinishRerun.(@exercise) } }
    wait_for_locks(1)
    finish_waiting << true
    [publishing, finishing].each(&:join)

    # This thread read the solution before the others changed it
    ActiveRecord::Base.connection.clear_query_cache

    assert_moved [submission], "new"
    assert_cached_columns_correct
  end

  test "an iteration added while the exercise finishes decides where its solution goes" do
    old = create_representation("old", 1)
    submission = create_submissions(1, old).first
    process!(submission, "new", :rerun)
    newer = create_representation("newer", 2)
    solution = Solution.find(submission.solution_id)
    assert_nil solution.published_iteration_id

    # Another transaction holds the solution's lock while the student's new
    # iteration and its representation are stored. UpdatePublishedExerciseRepresentation
    # takes the same lock when it works out the solution's representation.
    added = Queue.new
    finish_waiting = Queue.new
    adding = in_thread do
      Solution.transaction do
        Solution.lock("FOR NO KEY UPDATE").find(solution.id)
        new_submission = create(:submission, solution:, tests_status: :passed)
        create(:submission_representation, submission: new_submission, ast: newer.ast)
        create(:iteration, submission: new_submission, solution:)
        added << true
        finish_waiting.pop(timeout: 5)
      end
    end
    added.pop
    finishing = in_thread { ActiveRecord::Base.cache { Submission::Representation::FinishRerun.(@exercise) } }
    wait_for_locks(1)
    finish_waiting << true
    [adding, finishing].each(&:join)
    ActiveRecord::Base.connection.clear_query_cache

    assert_equal newer, solution.reload.published_exercise_representation
    assert_cached_columns_correct
  end

  test "a locked representation can still be referenced by another transaction" do
    representation = create_representation("new", 2)
    solution = create(:practice_solution, exercise: @exercise)

    errors = representation.with_no_key_lock do
      each_concurrently([solution], threads: 1) do
        Solution.transaction do
          Solution.connection.execute("SET LOCAL lock_timeout = '500ms'")
          solution.update_column(:published_exercise_representation_id, representation.id)
        end
      end
    end

    assert_empty errors
  end

  private
  def create_representation(ast, representer_version, *traits, **attributes)
    solution = create(:practice_solution, exercise: @exercise, user: create(:user))
    create(:exercise_representation, *traits, exercise: @exercise, ast:, representer_version:, num_submissions: 0,
      source_submission: create(:submission, solution:), **attributes)
  end

  def create_submissions(num, old_representation)
    submissions = Array.new(num) do
      solution = create(:practice_solution, :published, exercise: @exercise, published_exercise_representation: old_representation)
      submission = create(:submission, solution:, tests_status: :passed,
        representation_status: old_representation ? :generated : :queued)
      create(:submission_representation, submission:, ast: old_representation.ast) if old_representation
      create(:iteration, submission:)
      submission
    end
    Exercise::Representation::Recache.(old_representation) if old_representation
    clear_enqueued_jobs
    submissions
  end

  def process_concurrently(runs, threads: 4)
    errors = each_concurrently(runs, threads:) do |submission, ast, reason|
      next Submission::Representation::FinishRerun.(ast) if submission == :finish

      process!(submission, ast, reason)
      yield submission if block_given?
    end

    assert_empty(errors.map(&:message))
  end

  def process!(submission, ast, reason)
    Submission::Representation::ProcessResults.(
      Submission.find(submission.id), submission.git_sha, reason,
      SecureRandom.uuid, 200, ast, digest(ast), {}, 2, 1
    )
  end

  def finish! = Submission::Representation::FinishRerun.(@exercise)

  WAITING_FOR_LOCKS = "SELECT COUNT(*) FROM pg_locks WHERE NOT granted".freeze
  private_constant :WAITING_FOR_LOCKS

  def in_thread(&block) = ::Thread.new { ActiveRecord::Base.connection_pool.with_connection(&block) }

  def wait_for_locks(num)
    100.times do
      return if ActiveRecord::Base.uncached { ActiveRecord::Base.connection.select_value(WAITING_FOR_LOCKS) } >= num

      sleep 0.05
    end

    flunk "#{num} queries didn't wait for locks"
  end

  def assert_moved(submissions, ast)
    submissions.each do |submission|
      submission = Submission.find(submission.id)
      assert_equal representation(ast), submission.exercise_representation
      assert_equal representation(ast), submission.solution.published_exercise_representation
      assert submission.representation_generated?
    end
  end

  # The columns are the same as a full recache gives
  def assert_cached_columns_correct
    cached = cached_columns
    Exercise::Representation.find_each do |representation|
      Exercise::Representation::Recache.(representation, force: true)
      Exercise::Representation::UpdateNumSubmissions.(representation)
    end

    assert_equal cached_columns, cached
  end

  def cached_columns
    Exercise::Representation.order(:id).pluck(:id, :num_published_solutions, :oldest_solution_id, :prestigious_solution_id,
      :prestigious_solution_num_loc, :prestigious_solution_author_track_reputation, :num_submissions)
  end

  def representation(ast) = Exercise::Representation.find_by!(exercise: @exercise, ast:, representer_version: 2)
  def digest(ast) = Submission::Representation.digest_ast(ast)
  def command_name(job) = (job["arguments"] || job[:args]).first.to_s
end

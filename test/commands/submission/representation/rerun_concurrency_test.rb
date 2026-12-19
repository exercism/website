require "test_helper"
require_relative "../../../support/concurrency_helpers"

# Reruns of one track run on many workers at once, next to new submissions.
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

    assert_moved to_two, "two"
    assert_moved to_one, "one"
    assert_cached_columns_correct
  end

  test "the same solution is moved twice at once" do
    old = create_representation("old", 1)
    submissions = create_submissions(12, old)

    process_concurrently(submissions.flat_map { |submission| [[submission, "new", :rerun]] * 2 }, threads: 2)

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

    submissions.each.with_index do |group, idx|
      assert_moved group.flatten, "new #{idx}"
      assert_equal live[idx].feedback_author, representation("new #{idx}").feedback_author
    end
    assert_cached_columns_correct
  end

  test "a rerun at the same time as new submissions" do
    old = create_representation("old", 1, :with_feedback)
    submissions = create_submissions(16, old)
    new_submissions = create_submissions(16, nil)

    # Some of the old submissions have a normal run at the same time too
    runs = submissions.zip(new_submissions).flat_map do |submission, new_submission|
      [[submission, "new", :rerun], [submission, "new", nil], [new_submission, "new", nil]]
    end
    process_concurrently(runs) do |submission|
      Solution::UpdatePublishedExerciseRepresentation.(Solution.find(submission.solution_id))
    end

    assert_moved submissions + new_submissions, "new"
    assert_equal old.feedback_author, representation("new").feedback_author

    # A normal run leaves the count to the recache that it queues
    perform_enqueued_jobs(only: ->(job) { command_name(job).include?("Recache") })
    assert_cached_columns_correct
    assert_equal 32, representation("new").num_published_solutions
  end

  test "publishing a solution during its rerun doesn't put the old representation back" do
    old = create_representation("old", 1)
    submission = create_submissions(1, old).first
    submission.solution.update_column(:published_exercise_representation_id, nil)

    # This pauses after it has read the old representation, so that the rerun
    # can overtake it, unless the rerun has to wait for its lock.
    solution = Solution.find(submission.solution_id)
    reading = Queue.new
    rerun_finished = Queue.new
    solution.define_singleton_method(:update!) do |**attributes|
      reading << true
      rerun_finished.pop(timeout: 0.5)
      super(**attributes)
    end
    publishing = ::Thread.new do
      ActiveRecord::Base.connection_pool.with_connection { Solution::UpdatePublishedExerciseRepresentation.(solution) }
    end
    reading.pop
    process!(submission, "new", :rerun)
    rerun_finished << true
    publishing.join

    assert_moved [submission], "new"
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

  test "processes a rerun again after a deadlock" do
    old = create_representation("old", 1)
    submission = create_submissions(1, old).first
    Solution.any_instance.stubs(:update_column).raises(ActiveRecord::Deadlocked, "deadlock detected").then.
      raises(ActiveRecord::LockWaitTimeout, "lock timeout")

    process!(submission, "new", :rerun)

    Solution.any_instance.unstub(:update_column)
    assert_enqueued_jobs(1, only: ->(job) { command_name(job) == "Submission::Representation::ProcessResults::InBackground" })
    perform_enqueued_jobs

    assert_moved [submission], "new"
    assert_cached_columns_correct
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
      process!(submission, ast, reason)
      yield submission if block_given?
    end

    assert_empty(errors.map(&:message))
    # The locks are taken in an order that never needs this
    assert_no_enqueued_jobs(only: ->(job) { command_name(job).end_with?("ProcessResults::InBackground") })
  end

  def process!(submission, ast, reason)
    Submission::Representation::ProcessResults.(
      Submission.find(submission.id), submission.git_sha, reason,
      SecureRandom.uuid, 200, ast, digest(ast), {}, 2, 1
    )
  end

  def assert_moved(submissions, ast)
    submissions.each do |submission|
      submission = Submission.find(submission.id)
      assert_equal representation(ast), submission.exercise_representation
      assert_equal representation(ast), submission.solution.published_exercise_representation
      assert submission.representation_generated?
    end
  end

  def assert_cached_columns_correct
    assert_published_counts_correct

    perform_enqueued_jobs(only: ->(job) { command_name(job).include?("Recache") })
    assert_published_counts_correct
    Exercise::Representation.find_each do |representation|
      assert_equal [representation.published_solutions.minimum(:id)], [representation.oldest_solution_id]
    end
  end

  def assert_published_counts_correct
    Exercise::Representation.find_each do |representation|
      assert_equal representation.published_solutions.count, representation.num_published_solutions
    end
  end

  def representation(ast) = Exercise::Representation.find_by!(ast:, representer_version: 2)
  def digest(ast) = Submission::Representation.digest_ast(ast)
  def command_name(job) = (job["arguments"] || job[:args]).first.to_s
end

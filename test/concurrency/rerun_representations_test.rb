require "test_helper"

return unless ConcurrencyHelpers.own_database?

# Students submit and publish while a track is rerun.
class Submission::Representation::RerunConcurrencyTest < ActiveSupport::TestCase
  include ConcurrencyHelpers

  setup do
    @exercise = create :practice_exercise
    Submission::TestRun::Init.expects(:call).never
  end

  test "a rerun at the same time as new submissions and the exercise's finish" do
    old = create_representation("old", 1, :with_feedback)
    submissions = create_submissions(16, old)
    new_submissions = create_submissions(16, nil)

    # Some of the old submissions have a normal run at the same time too
    runs = submissions.zip(new_submissions).flat_map do |submission, new_submission|
      [[submission, :rerun], [submission, nil], [new_submission, nil], [:finish, nil]]
    end
    errors = each_concurrently(runs) do |submission, reason|
      next Submission::Representation::FinishRerun.(@exercise) if submission == :finish

      process!(submission, reason)
      Solution::UpdatePublishedExerciseRepresentation.(Solution.find(submission.solution_id))
    end
    assert_empty(errors.map(&:message))

    # The jobs that the normal runs and the finishes queued
    perform_jobs_matching(/Recache|FinishRerun|NumSubmissions/)
    assert_moved submissions + new_submissions
    assert_equal old.feedback_author, representation.feedback_author
    assert_cached_columns_correct
    assert_equal 32, representation.num_published_solutions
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

    process!(submission, :rerun)
    # Jobs run with the query cache on
    finishing = in_thread { ActiveRecord::Base.cache { Submission::Representation::FinishRerun.(@exercise) } }
    wait_for_locks(1)
    finish_waiting << true
    [publishing, finishing].each(&:join)
    perform_jobs_matching(/FinishRerun|RecacheAfterRerun/)

    # This thread read the solution before the others changed it
    ActiveRecord::Base.connection.clear_query_cache
    assert_moved [submission]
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

  def process!(submission, reason)
    Submission::Representation::ProcessResults.(
      Submission.find(submission.id), submission.git_sha, reason,
      SecureRandom.uuid, 200, "new", Submission::Representation.digest_ast("new"), {}, 2, 1
    )
  end

  def perform_jobs_matching(pattern)
    matching = ->(job) { command_name(job).match?(pattern) }
    perform_enqueued_jobs(only: matching) while enqueued_jobs.any?(&matching)
  end

  def in_thread(&block) = ::Thread.new { ActiveRecord::Base.connection_pool.with_connection(&block) }

  def wait_for_locks(num)
    100.times do
      waiting = ActiveRecord::Base.uncached do
        ActiveRecord::Base.connection.select_value("SELECT COUNT(*) FROM pg_locks WHERE NOT granted")
      end
      return if waiting >= num

      sleep 0.05
    end

    flunk "#{num} queries didn't wait for locks"
  end

  def assert_moved(submissions)
    submissions.each do |submission|
      submission = Submission.find(submission.id)
      assert_equal representation, submission.exercise_representation
      assert_equal representation, submission.solution.published_exercise_representation
      assert submission.representation_generated?
    end
  end

  # The columns are the same as a full recache gives
  def assert_cached_columns_correct
    cached = cached_columns
    Exercise::Representation.find_each { |representation| Exercise::Representation::Recache.(representation, count_submissions_now: true) }

    assert_equal cached_columns, cached
  end

  def cached_columns
    Exercise::Representation.order(:id).pluck(:id, :num_published_solutions, :oldest_solution_id, :prestigious_solution_id,
      :prestigious_solution_num_loc, :prestigious_solution_author_track_reputation, :num_submissions)
  end

  def representation = Exercise::Representation.find_by!(exercise: @exercise, ast: "new", representer_version: 2)
  def command_name(job) = (job["arguments"] || job[:args]).first.to_s
end

require "test_helper"

class Submission::Representation::ProcessResultsTest < ActiveSupport::TestCase
  setup do
    @solution = create :practice_solution, :published
    @submission = create :submission, solution: @solution, tests_status: :passed
    create :iteration, submission: @submission
  end

  test "a failed run keeps the representation, the feedback and the published solution's group" do
    process!("a")
    Exercise::Representation.last.update!(feedback_markdown: "x", feedback_author: create(:user), feedback_type: :essential)
    perform_representation_jobs
    assert_in_group "a"

    process!(nil, ops_status: 500)
    perform_representation_jobs

    assert_in_group "a"
    assert @submission.reload.representation_exceptioned?
    assert @submission.representer_feedback

    process!("a")
    perform_representation_jobs

    assert_in_group "a"
    assert @submission.reload.representation_generated?
  end

  test "a run that can't save its exercise representation keeps the old one" do
    process!("a")
    Exercise::Representation::CreateOrUpdate.stubs(:call).raises("broken")

    assert_raises(RuntimeError) { process!("b") }

    assert_representation "a"
  end

  test "a submission is in the group of its latest successful run" do
    process!("a", representer_version: 1)
    process!("b", representer_version: 2)
    assert_representation "b"

    process!("a", representer_version: 1)
    perform_representation_jobs

    assert_in_group "a"
  end

  test "a repeat of an earlier job doesn't move the submission back" do
    process!("a", tooling_job_id: "job 1")
    process!("b", tooling_job_id: "job 2")
    process!("a", tooling_job_id: "job 1")

    assert_representation "b"
    assert_equal 2, Submission::Representation.count
  end

  test "repeated results don't add links" do
    3.times { process!("a") }
    assert_equal 1, Submission::Representation.count

    3.times { process!(nil, ops_status: 500) }
    assert_equal 2, Submission::Representation.count
  end

  test "a rerun's result that raises is reported, and the request still succeeds" do
    Rails.env.stubs(:production?).returns(true)
    Submission::Representation::ProcessRerun.stubs(:call).raises(RuntimeError, "broken")
    Sentry.expects(:capture_exception).once

    process!("a", reason: :rerun)
  end

  test "a rerun's result that hits a database problem fails the request, so that it's sent again" do
    Submission::Representation::ProcessRerun.stubs(:call).raises(ActiveRecord::LockWaitTimeout, "lock")
    Sentry.expects(:capture_exception).never

    assert_raises(ActiveRecord::LockWaitTimeout) { process!("a", reason: :rerun) }
  end

  private
  def process!(ast, ops_status: 200, representer_version: 1, tooling_job_id: SecureRandom.uuid, reason: nil)
    Submission::Representation::ProcessResults.(
      Submission.find(@submission.id), @submission.git_sha, reason, tooling_job_id, ops_status,
      ast, Submission::Representation.digest_ast(ast), {}, representer_version, 1
    )
  end

  def perform_representation_jobs
    2.times { perform_enqueued_jobs(only: ->(job) { job[:args].first.to_s.match?(/UpdatePublished|Recache|UpdateNum/) }) }
  end

  def assert_representation(ast)
    assert_equal ast, Submission.find(@submission.id).exercise_representation.ast
    assert_equal ast, Submission.includes(:exercise_representation).find(@submission.id).exercise_representation.ast
  end

  def assert_in_group(ast)
    assert_representation ast
    representation = @solution.reload.published_exercise_representation
    assert_equal ast, representation.ast
    assert_equal 1, representation.num_published_solutions
    assert_equal [@solution], Solution::SearchViaRepresentations.(@solution.exercise).to_a
  end
end

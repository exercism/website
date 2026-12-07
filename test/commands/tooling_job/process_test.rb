require 'test_helper'

class ToolingJob::ProcessTest < ActiveSupport::TestCase
  test "proxies to test run" do
    submission = create :submission
    execution_status = "job-status"
    results = { 'some' => 'result' }
    job = create_test_runner_job!(
      submission,
      execution_status:,
      results:
    )

    Submission::TestRun::Process.expects(:call).with(job)

    ToolingJob::Process.(job.id)
  end

  test "proxies to representer" do
    submission = create :submission
    execution_status = "job-status"
    job = create_representer_job!(
      submission,
      execution_status:,
      ast: nil,
      mapping: nil
    )

    Submission::Representation::Process.expects(:call).with(job)

    ToolingJob::Process.(job.id)
  end

  test "proxies to analyzer" do
    submission = create :submission
    execution_status = "job-status"
    job = create_analyzer_job!(
      submission,
      execution_status:,
      data: nil
    )

    Submission::Analysis::Process.expects(:call).with(job)

    ToolingJob::Process.(job.id)
  end

  test "set status to processed" do
    submission = create :submission

    job = create_analyzer_job!(
      submission,
      execution_status: "job-status",
      data: nil
    )

    ToolingJob::Process.(job.id)

    redis = Exercism.redis_tooling_client
    assert_nil redis.lindex(Exercism::ToolingJob.key_for_executed, 0)
  end

  test "marks a repeated test runner job as processed" do
    submission = create :submission
    job = create_test_runner_job!(submission, execution_status: 200, results: { 'status' => 'pass' })

    # The first delivery is still running when the orchestrator sends the job again
    Submission::TestRun::Process.(job)
    ToolingJob::Process.(job.id)

    assert_equal 1, Submission::TestRun.where(tooling_job_id: job.id).count
    assert_nil Exercism.redis_tooling_client.get("job:#{job.id}")
  end

  test "marks a repeated representer job as processed" do
    submission = create :submission
    job = create_representer_job!(submission, execution_status: 200, ast: "my ast")

    # The first delivery is still running when the orchestrator sends the job again
    Submission::Representation::Process.(job)
    ToolingJob::Process.(job.id)

    assert_equal 1, Submission::Representation.where(tooling_job_id: job.id).count
    assert_nil Exercism.redis_tooling_client.get("job:#{job.id}")
  end

  test "marks a repeated analyzer job as processed" do
    submission = create :submission
    job = create_analyzer_job!(submission, execution_status: 200, data: { 'comments' => [] })

    # The first delivery is still running when the orchestrator sends the job again
    Submission::Analysis::Process.(job)
    ToolingJob::Process.(job.id)

    assert_equal 1, Submission::Analysis.where(tooling_job_id: job.id).count
    assert_nil Exercism.redis_tooling_client.get("job:#{job.id}")
  end

  test "does nothing if the job has already been processed" do
    submission = create :submission
    job = create_test_runner_job!(submission, execution_status: 200, results: { 'status' => 'pass' })

    # The first delivery finishes and deletes the job's data before the
    # orchestrator sends the job again
    ToolingJob::Process.(job.id)
    ToolingJob::Process.(job.id)

    assert_equal 1, Submission::TestRun.where(tooling_job_id: job.id).count
  end

  test "does nothing if the job never existed" do
    ToolingJob::DeleteFromEFS.expects(:defer).never

    ToolingJob::Process.(SecureRandom.compact_uuid)
  end
end

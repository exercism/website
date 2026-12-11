require "test_helper"

class MandateInitializerTest < ActiveJob::TestCase
  class TestCommand
    include Mandate

    queue_as :mandate_initializer_test

    initialize_with :value

    def call = value
  end

  test "defer queues the job straight away outside a transaction" do
    job = TestCommand.defer("hello")

    assert_enqueued_jobs 1, only: MandateJob
    assert_enqueued_with job: MandateJob, args: [TestCommand.name, "hello"], queue: "mandate_initializer_test"
    assert job.job_id.present?
  end

  test "defer inside a transaction queues the job once it commits" do
    job = nil
    ActiveRecord::Base.transaction do
      job = TestCommand.defer("hello")

      assert_no_enqueued_jobs only: MandateJob
      assert job.job_id.present?
    end

    assert_enqueued_jobs 1, only: MandateJob
    assert_equal job.job_id, enqueued_jobs.last["job_id"]
  end

  test "defer inside a nested transaction waits for the outermost one to commit" do
    ActiveRecord::Base.transaction do
      ActiveRecord::Base.transaction(requires_new: true) do
        TestCommand.defer("hello")
      end

      assert_no_enqueued_jobs only: MandateJob
    end

    assert_enqueued_jobs 1, only: MandateJob
  end

  test "defer inside a transaction that rolls back never queues the job" do
    ActiveRecord::Base.transaction do
      TestCommand.defer("hello")
      raise ActiveRecord::Rollback
    end

    assert_no_enqueued_jobs only: MandateJob
  end

  test "defer counts the wait from the commit" do
    freeze_time do
      ActiveRecord::Base.transaction do
        TestCommand.defer("hello", wait: 30.seconds)
        travel 10.seconds
      end

      assert_enqueued_with job: MandateJob, args: [TestCommand.name, "hello"], at: 30.seconds.from_now
    end
  end

  test "defer inside a transaction passes the prerequisites' job ids" do
    prereq = nil
    ActiveRecord::Base.transaction do
      prereq = TestCommand.defer("first")
      TestCommand.defer("second", prereq_jobs: [prereq])
    end

    assert_enqueued_jobs 2, only: MandateJob
    assert_enqueued_with job: MandateJob, args: [
      TestCommand.name, "second", { prereq_jobs: [{ job_id: prereq.job_id, queue_name: "mandate_initializer_test" }] }
    ]
  end

  test "a job waits while a prerequisite is still in its Sidekiq queue" do
    queue = "mandate_initializer_test_#{SecureRandom.hex(6)}"
    prereq = TestCommand.defer("first")
    Sidekiq::Client.push("class" => "MandateJob", "queue" => queue, "args" => [{ "job_id" => prereq.job_id }])

    assert_raises MandateJob::PreqJobNotFinishedError do
      MandateJob.perform_now(TestCommand.name, "second", prereq_jobs: [{ job_id: prereq.job_id, queue_name: queue }])
    end

    Sidekiq::Queue.new(queue).clear
    assert_equal "second",
      MandateJob.perform_now(TestCommand.name, "second", prereq_jobs: [{ job_id: prereq.job_id, queue_name: queue }])
  ensure
    Sidekiq::Queue.new(queue).clear
  end

  test "a job waits while a prerequisite with a Sidekiq jid is still in its queue" do
    queue = "mandate_initializer_test_#{SecureRandom.hex(6)}"
    jid = Sidekiq::Client.push("class" => "MandateJob", "queue" => queue, "args" => [{}])

    assert_raises MandateJob::PreqJobNotFinishedError do
      MandateJob.perform_now(TestCommand.name, "second", prereq_jobs: [{ job_id: jid, queue_name: queue }])
    end
  ensure
    Sidekiq::Queue.new(queue).clear
  end
end

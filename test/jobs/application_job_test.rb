require "test_helper"

class ApplicationJobTest < ActiveJob::TestCase
  class TestDeadlockedJob < ApplicationJob
    def perform
      raise ActiveRecord::Deadlocked
    end
  end

  class TestAwsSigv4MissingCredentialsJob < ApplicationJob
    def perform
      raise Aws::Sigv4::Errors::MissingCredentialsError
    end
  end

  class TestAwsMissingCredentialsJob < ApplicationJob
    def perform
      raise Aws::Errors::MissingCredentialsError, "credentials not set"
    end
  end

  class TestFaradayConnectionFailedJob < ApplicationJob
    def perform
      raise Faraday::ConnectionFailed, "end of file reached"
    end
  end

  class TestDeserializationJob < ApplicationJob
    def perform
      # ActiveJob::DeserializationError uses $! so this needs
      # wrapping like this.

      raise
    rescue StandardError
      raise ActiveJob::DeserializationError
    end
  end

  class TestDeserializationWithUserJob < ApplicationJob
    def perform(user)
      user.update(name: "new")
    end
  end

  class TestAfterCommitJob < ApplicationJob
    def perform; end
  end

  test "a job queued inside a transaction is queued once it commits" do
    ActiveRecord::Base.transaction do
      TestAfterCommitJob.perform_later

      assert_no_enqueued_jobs only: TestAfterCommitJob
    end

    assert_enqueued_jobs 1, only: TestAfterCommitJob
  end

  test "a job queued inside a transaction that rolls back is never queued" do
    ActiveRecord::Base.transaction do
      TestAfterCommitJob.perform_later
      raise ActiveRecord::Rollback
    end

    assert_no_enqueued_jobs only: TestAfterCommitJob
  end

  test "deadlock retries the job" do
    assert_enqueued_with(job: TestDeadlockedJob) do
      TestDeadlockedJob.perform_now
    end
  end

  test "Aws::Sigv4 missing credentials retries the job" do
    assert_enqueued_with(job: TestAwsSigv4MissingCredentialsJob) do
      TestAwsSigv4MissingCredentialsJob.perform_now
    end
  end

  test "Aws::Errors missing credentials retries the job" do
    assert_enqueued_with(job: TestAwsMissingCredentialsJob) do
      TestAwsMissingCredentialsJob.perform_now
    end
  end

  test "Faraday::ConnectionFailed retries the job" do
    assert_enqueued_with(job: TestFaradayConnectionFailedJob) do
      TestFaradayConnectionFailedJob.perform_now
    end
  end

  test "Deserialization raises for non-active-record exception" do
    assert_raises ActiveJob::DeserializationError do
      TestDeserializationJob.perform_now
    end
  end

  test "Deserialization drops the job with a missing model" do
    # Don't sleep when testing things else we'll be here all day!
    Mocha::Configuration.override(stubbing_non_public_method: :allow) do
      ApplicationJob.any_instance.stubs(:sleep)
    end

    user = create :user
    user.destroy

    User.expects(:find).with(user.id.to_s).raises(ActiveRecord::RecordNotFound)
    perform_enqueued_jobs do
      TestDeserializationWithUserJob.perform_later(user)
    end
  end

  test "Deserialization drops silently if record is gone" do
    # Don't sleep when testing things else we'll be here all day!
    Mocha::Configuration.override(stubbing_non_public_method: :allow) do
      ApplicationJob.any_instance.stubs(:sleep)
    end

    user = create :user
    user.destroy

    exception = ActiveRecord::RecordNotFound.new('', 'User', :id, user.id.to_s)
    User.expects(:find).with(user.id.to_s).raises(exception).times(21)

    perform_enqueued_jobs do
      TestDeserializationWithUserJob.perform_later(user)
    end
  end

  test "Deserialization retries then runs if model appears successfully" do
    # Don't sleep when testing things else we'll be here all day!
    Mocha::Configuration.override(stubbing_non_public_method: :allow) do
      ApplicationJob.any_instance.stubs(:sleep)
    end

    user = create :user, name: 'old'

    # The first lookup fails, as it would if the user hadn't been committed yet.
    # The lookup in the retry loop and the retried job then both find the user.
    # A second thread that creates the user could outlive the test and keep
    # using its database connection, so the lookups are stubbed.
    exception = ActiveRecord::RecordNotFound.new('', 'User', :id, user.id.to_s)
    User.expects(:find).with(user.id.to_s).raises(exception).then.returns(user).times(3)

    perform_enqueued_jobs do
      TestDeserializationWithUserJob.perform_later(user)
    end

    # The job should change this.
    assert_equal 'new', user.reload.name
  end
end

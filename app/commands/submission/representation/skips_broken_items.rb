# A rerun works through an exercise's submissions, solutions and
# representations one at a time. If one of them raises, the error goes to
# Sentry, and the rerun carries on with the next one. An error that isn't about
# the item fails the whole job, so that the job system tries it again.
module Submission::Representation::SkipsBrokenItems
  SYSTEM_ERRORS = [
    ActiveRecord::ConnectionNotEstablished, ActiveRecord::QueryAborted,
    ActiveRecord::TransactionRollbackError, ActiveRecord::LockWaitTimeout,
    RedisClient::ConnectionError, Submission::Representation::Generate::RosettaTemporarilyUnavailable
  ].freeze

  private
  def skipping_if_broken(item)
    yield
  rescue *SYSTEM_ERRORS
    raise
  rescue StandardError => e
    Sentry.capture_exception(e, extra: { "#{item.model_name.param_key}_id": item.id })
  end
end

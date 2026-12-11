require 'mandate'
require Rails.root.join('app', "jobs", "application_job").to_s

class MandateJob < ApplicationJob
  class MandateJobNeedsRequeuing < RuntimeError
    attr_reader :wait

    def initialize(wait)
      @wait = wait
      super(nil)
    end
  end

  class PreqJobNotFinishedError < RuntimeError
    def initialize(job_id)
      @job_id = job_id
      super(nil)
    end

    def to_s
      "Unfinished job: #{job_id}"
    end

    private
    attr_reader :job_id
  end

  def perform(cmd, *args, **kwargs)
    __guard_prereq_jobs__!(kwargs.delete(:prereq_jobs))

    instance = cmd.constantize.new(*args, **kwargs)
    instance.define_singleton_method(:requeue_job!) { |wait| raise MandateJobNeedsRequeuing, wait }
    self.define_singleton_method :guard_against_deserialization_errors? do
      return true unless instance.respond_to?(:guard_against_deserialization_errors?)

      instance.guard_against_deserialization_errors?
    end

    instance.()
  rescue MandateJobNeedsRequeuing => e
    cmd.constantize.defer(
      *args,
      **kwargs.merge(wait: e.wait)
    )
  end

  def __guard_prereq_jobs__!(prereq_jobs)
    return unless prereq_jobs.present?

    prereq_jobs.each do |job|
      id = job[:job_id]

      # If the job is either in its queue, or in the retry queue
      # then we raise an exception to abort the job and retry later.
      raise PreqJobNotFinishedError, id if __job_pending__?(id, job[:queue_name])
    end
  end

  # defer identifies each prerequisite by its Active Job id, because a job deferred
  # inside a transaction has no Sidekiq jid until the transaction commits.
  # Jobs queued by older code identify their prerequisites by Sidekiq jid, so we match both.
  def __job_pending__?(id, queue_name)
    matches = lambda do |record|
      record.jid == id || (record.args.first.is_a?(Hash) && record.args.first["job_id"] == id)
    end

    Sidekiq::Queue.new(queue_name).any?(&matches) ||
      Sidekiq::RetrySet.new.scan(id).any?(&matches)
  end
end

module Mandate
  module ActiveJobQueuer
    def self.extended(base)
      class << base
        def queue_as(queue)
          @active_job_queue = queue
        end

        def active_job_queue
          @active_job_queue || :default
        end
      end
    end

    # A defer made inside a transaction waits until the outermost transaction
    # commits, so the job always finds the data it was deferred for.
    # If the transaction rolls back, the job is never queued.
    #
    # This returns the job straight away, before it is queued. Its job_id is set,
    # so it can be passed to another defer as one of its prereq_jobs.
    def defer(*args, wait: nil, **kwargs)
      # We need to convert the jobs to a hash before we serialize as there's no serialization
      # format for a job. We do this here to avoid cluttering the codebase with this logic.
      if (prereqs = kwargs.delete(:prereq_jobs)).present?
        kwargs[:prereq_jobs] = prereqs.map do |job|
          {
            job_id: job.job_id,
            queue_name: job.queue_name
          }
        end
      end

      MandateJob.new(self.name, *args, **kwargs).tap do |job|
        job.set(queue: active_job_queue)
        ActiveRecord.after_all_transactions_commit { job.enqueue(wait:) }
      end
    end
  end

  def self.included(base)
    # Upstream
    base.extend(Memoize)
    base.extend(CallInjector)
    base.extend(InitializerInjector)

    # New
    base.extend(ActiveJobQueuer)
  end
end

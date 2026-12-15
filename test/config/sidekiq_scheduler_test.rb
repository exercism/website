require "test_helper"
require "sidekiq/scheduled"

# Nothing else in the suite runs Sidekiq's scheduler, so a gem that breaks
# it would only show up in production.
class SidekiqSchedulerTest < ActiveSupport::TestCase
  test "the scheduler moves a due job onto its queue and can wait for the next poll" do
    queue = "scheduler-test-#{SecureRandom.hex(4)}"
    config = Sidekiq::Config.new
    config.redis = { url: Exercism.config.sidekiq_redis_url, db: 15 }
    config[:poll_interval_average] = 0.01
    config.logger = Logger.new(IO::NULL)

    Sidekiq::Client.new(config:).push("class" => "MandateJob", "args" => [], "queue" => queue, "at" => 1.second.ago.to_f)

    poller = Sidekiq::Scheduled::Poller.new(config)
    poller.enqueue

    assert_equal(1, config.redis { |redis| redis.("LLEN", "queue:#{queue}") })

    # Terminating the poller wakes its sleeper, so the first wait returns at once.
    poller.terminate
    poller.send(:initial_wait)
    poller.send(:wait)
  ensure
    config&.redis { |redis| redis.("DEL", "queue:#{queue}") }
  end
end

require "test_helper"
require "sidekiq/scheduled"

# Nothing else in the suite starts Sidekiq's own threads, so a gem that breaks
# the scheduler would only show up in production.
class SidekiqSchedulerTest < ActiveSupport::TestCase
  test "the scheduler moves a due job onto its queue" do
    queue = "scheduler-test-#{SecureRandom.hex(4)}"
    config = Sidekiq::Config.new
    config.redis = { url: Exercism.config.sidekiq_redis_url, db: 15 }
    config[:poll_interval_average] = 1
    config.logger = Logger.new(IO::NULL)

    Sidekiq::Client.new(config:).push("class" => "MandateJob", "args" => [], "queue" => queue, "at" => 1.second.ago.to_f)

    poller = Sidekiq::Scheduled::Poller.new(config)
    poller.start

    moved = false
    60.times do
      moved = config.redis { |redis| redis.("LLEN", "queue:#{queue}") } == 1
      break if moved

      sleep 0.25
    end

    assert moved
  ensure
    poller&.terminate
    config&.redis { |redis| redis.("DEL", "queue:#{queue}") }
  end
end

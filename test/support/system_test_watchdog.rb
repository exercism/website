# If a system test hangs in CI, the job runs until its timeout cancels it, and
# the log doesn't say which test it was. This fails any test that runs for
# longer than LIMIT, and prints the test's name and what every thread was
# doing. If the test still hasn't finished GRACE seconds later (for example,
# because its teardown hangs too), the run stops.
module SystemTestWatchdog
  LIMIT = 90
  GRACE = 60

  class TimedOut < StandardError; end

  def run
    test_name = "#{self.class.name}##{name}"
    test_thread = Thread.current

    watchdog = Thread.new do
      sleep LIMIT
      SystemTestWatchdog.report("#{test_name} has run for #{LIMIT}s, so it will fail.")
      test_thread.raise(TimedOut, "#{test_name} ran for longer than #{LIMIT}s")

      sleep GRACE
      SystemTestWatchdog.report("#{test_name} is still running #{GRACE}s after it failed, so the run will stop.")
      exit!(1)
    end

    super
  ensure
    watchdog&.kill
  end

  def self.report(message)
    puts "", "------", "TEST TIMEOUT: #{message}", ""
    Thread.list.each do |thread|
      puts thread.inspect
      puts((thread.backtrace || []).map { |line| "  #{line}" })
      puts ""
    end
    puts "------", ""
    $stdout.flush
  end
end

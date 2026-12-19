namespace :test do
  desc 'Initiate exercism website'
  task zeitwerk: :environment do
    Rails.application.eager_load!
    puts 'Successfully loaded Rails. Zeitwerk is happy'
  end

  desc 'Run the tests that need several real database connections, in their own process and database'
  task concurrency: :environment do
    env = {
      "RAILS_ENV" => "test",
      "CONCURRENCY_TESTS" => "true",
      "PARALLEL_WORKERS" => "1",
      "EXERCISM_TEST_SUFFIX" => [ENV.fetch("EXERCISM_TEST_SUFFIX", nil), "concurrency"].compact_blank.join("_")
    }
    sh env, "bin/rails db:test:prepare"
    sh env, "bin/rails test test/concurrency"
  end
end

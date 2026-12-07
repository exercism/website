require 'digest'

# Setting EXERCISM_TEST_SUFFIX (for example to the branch name) gives a test
# run its own database and its own Redis namespace, so several checkouts can
# run the tests at the same time. When it is unset, tests use the
# exercism_pg_test database and the "test" Redis namespace, as CI does.
module TestSuffix
  # Postgres names are limited to 63 characters, and "exercism_pg_test_" takes 17.
  MAX_LENGTH = 40

  def self.value
    return @value if defined?(@value)

    raw = ENV.fetch("EXERCISM_TEST_SUFFIX", "")
    clean = raw.downcase.gsub(/[^a-z0-9]+/, "_").delete_prefix("_").delete_suffix("_")
    clean = "#{clean[0, MAX_LENGTH - 9]}_#{Digest::SHA256.hexdigest(raw)[0, 8]}" if clean.length > MAX_LENGTH
    @value = clean.empty? ? nil : clean
  end

  # When tests run in parallel, each worker process sets its number here, so
  # that it gets its own Redis namespace, git cache and S3 key prefix. Rails
  # gives each worker its own database by adding "-<worker>" to its name.
  singleton_class.attr_accessor :worker

  def self.database_name = ["exercism_pg_test", value].compact.join("_")
  def self.redis_namespace = ["test", value, worker].compact.join("_")

  # e.g. "my_branch-3/", or nil for a single run without a suffix (as in CI)
  def self.s3_key_prefix
    parts = [value, worker].compact
    "#{parts.join('-')}/" if parts.any?
  end
end

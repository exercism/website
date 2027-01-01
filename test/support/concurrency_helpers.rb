# For tests that need several real database connections at once. The usual test
# transaction can't be used, because other connections wouldn't see its rows, so
# this commits rows and empties the tables afterwards.
#
# These tests live in test/concurrency and only run with
# `bin/rails test:concurrency`, which gives them their own process and database.
# Each file starts with `return unless ConcurrencyHelpers.own_database?`, so any
# other test run defines none of its tests.
module ConcurrencyHelpers
  extend ActiveSupport::Concern

  # Only the test:concurrency task sets this, next to the name of its database.
  def self.own_database? = ENV.key?("CONCURRENCY_TESTS")

  included do
    raise "Run these tests with `bin/rails test:concurrency`" unless ConcurrencyHelpers.own_database?

    self.use_transactional_tests = false

    setup do
      raise "Run db:test:prepare, as these tables have rows: #{tables_with_rows}" if tables_with_rows.any?
    end

    teardown do
      connection = ActiveRecord::Base.connection
      connection.execute("TRUNCATE #{all_tables.map { |table| connection.quote_table_name(table) }.join(', ')}")
    end
  end

  # Calls the block with each item, on several threads with a connection each.
  # Returns the errors that were raised.
  def each_concurrently(items, threads: 4)
    queue = Queue.new(items).tap(&:close)
    errors = Queue.new

    Array.new(threads) do
      ::Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          while (item = queue.pop)
            begin
              yield item
            rescue StandardError => e
              errors << e
            end
          end
        end
      end
    end.each(&:join)

    Array.new(errors.size) { errors.pop }
  end

  private
  def all_tables = ActiveRecord::Base.connection.tables - %w[schema_migrations ar_internal_metadata]

  def tables_with_rows
    connection = ActiveRecord::Base.connection
    all_tables.select { |table| connection.select_value("SELECT EXISTS (SELECT 1 FROM #{connection.quote_table_name(table)})") }
  end
end

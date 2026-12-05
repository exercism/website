# These tasks only run against Postgres. On the production bastion, while the
# app is still on MySQL, run them with USE_POSTGRES=1 (see config/database.yml).
namespace :postgres do
  def ensure_postgres!
    # This reads the configured adapter, so the check doesn't open a connection.
    return if ActiveRecord::Base.connection_db_config.adapter.to_s.match?(/postg/i)

    abort "This task only runs against Postgres. Run it with USE_POSTGRES=1. Nothing was changed."
  end

  desc "Load the schema into Postgres with tables, columns and primary keys only. " \
       "Refuses to run if the database already has tables, unless called as postgres:load_tables[replace]. " \
       "Run postgres:finish_schema after copying the data."
  task :load_tables, [:replace] => :environment do |_, args|
    ensure_postgres!
    connection = ActiveRecord::Base.connection

    existing = connection.tables - %w[schema_migrations ar_internal_metadata]
    if existing.any? && args[:replace] != "replace"
      abort "#{connection.current_database} already has #{existing.size} tables. " \
            "Nothing was changed. To replace them, run postgres:load_tables[replace]."
    end

    puts "Loading the tables into #{connection.current_database}"
    PostgresSchemaCompat.tables_only = true
    ActiveRecord::Tasks::DatabaseTasks.load_schema(ActiveRecord::Base.connection_db_config, :ruby,
      Rails.root.join("db", "schema.rb").to_s)
    puts "Done. #{connection.tables.size} tables."
  end

  desc "Add indexes, foreign keys and generated columns to a schema loaded with postgres:load_tables. " \
       "Optional argument: indexes, foreign_keys or validate (default: all three, in that order)."
  task :finish_schema, [:phase] => :environment do |_, args|
    ensure_postgres!
    require "postgres_schema_finisher"
    PostgresSchemaFinisher.new(phases: args[:phase] ? [args[:phase]] : PostgresSchemaFinisher::PHASES).()
  end
end

# These tasks connect to Postgres with PostgresDatabase, whatever the app's
# database_adapter is, so they can run while the app is still on MySQL. They
# never open the MySQL connection.
namespace :postgres do
  desc "Load the schema into Postgres with tables, columns and primary keys only. " \
       "Refuses to run if the database already has tables, unless called as postgres:load_tables[replace]. " \
       "Run postgres:finish_schema after copying the data."
  task :load_tables, [:replace] => :environment do |_, args|
    replace = args[:replace] == "replace"
    db_config = PostgresDatabase.connect!
    connection = ActiveRecord::Base.connection

    existing = connection.tables - %w[schema_migrations ar_internal_metadata]
    if existing.any? && !replace
      abort "#{db_config.database} on #{db_config.host} already has #{existing.size} tables. " \
            "Nothing was changed. To replace them, run postgres:load_tables[replace]."
    end

    puts "Loading the tables into #{db_config.database} on #{db_config.host}"
    PostgresSchemaCompat.tables_only = true
    ActiveRecord::Tasks::DatabaseTasks.load_schema(db_config, :ruby, Rails.root.join("db/schema.rb").to_s)
    puts "Done. #{connection.tables.size} tables."
  end

  desc "Add indexes, foreign keys and generated columns to a schema loaded with postgres:load_tables. " \
       "Optional argument: indexes, foreign_keys or validate (default: all three, in that order)."
  task :finish_schema, [:phase] => :environment do |_, args|
    require "postgres_schema_finisher"
    PostgresSchemaFinisher.new(phases: args[:phase] ? [args[:phase]] : PostgresSchemaFinisher::PHASES).call
  end
end

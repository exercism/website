namespace :postgres do
  desc "Load the schema with tables, columns and primary keys only. Run postgres:finish_schema after copying the data."
  task load_tables: :environment do
    PostgresSchemaCompat.tables_only = true
    Rake::Task["db:schema:load"].invoke
  end

  desc "Add indexes, foreign keys and generated columns to a schema loaded with postgres:load_tables. " \
       "Optional argument: indexes, foreign_keys or validate (default: all three, in that order)."
  task :finish_schema, [:phase] => :environment do |_, args|
    require "postgres_schema_finisher"
    PostgresSchemaFinisher.new(phases: args[:phase] ? [args[:phase]] : PostgresSchemaFinisher::PHASES).call
  end
end

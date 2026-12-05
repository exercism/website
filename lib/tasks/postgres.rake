namespace :postgres do
  desc "Add indexes, foreign keys and generated columns to a schema loaded with SCHEMA_TABLES_ONLY=1. " \
       "Optional argument: indexes, foreign_keys or validate (default: all three, in that order)."
  task :finish_schema, [:phase] => :environment do |_, args|
    require "postgres_schema_finisher"
    PostgresSchemaFinisher.new(phases: args[:phase] ? [args[:phase]] : PostgresSchemaFinisher::PHASES).call
  end
end

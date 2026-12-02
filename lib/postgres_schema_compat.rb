# db/schema.rb is dumped from MySQL. This file lets Postgres load it
# unchanged, so the same schema file serves both databases while the
# website moves from MySQL to Postgres.
#
# Two things in the MySQL dump don't load on Postgres:
#
# 1. `size: :medium` and `size: :long` on text columns. Postgres has a
#    single unlimited `text` type, so the option is dropped.
# 2. `user_data.has_roles`, a MySQL virtual column that uses json_length().
#    On Postgres it becomes a stored generated column. (Postgres can only
#    index stored generated columns.)
#
# `charset:` and `collation:` on create_table are already ignored by the
# Postgres adapter.
module PostgresSchemaCompat
  MYSQL_JSON_LENGTH = /json_length\(`(\w+)`\)/

  module TableDefinition
    def new_column_definition(name, type, **options)
      options = options.except(:size)

      if options[:as].to_s.match?(MYSQL_JSON_LENGTH)
        options[:as] = options[:as].gsub(MYSQL_JSON_LENGTH) do
          column = Regexp.last_match(1)
          "CASE WHEN json_typeof(#{column}) = 'array' THEN json_array_length(#{column}) END"
        end
        options[:stored] = true
      end

      super(name, type, **options)
    end
  end

  module SchemaStatements
    def add_column(table_name, column_name, type, **options)
      super(table_name, column_name, type, **options.except(:size))
    end
  end
end

ActiveSupport.on_load(:active_record_postgresqladapter) do
  ActiveRecord::ConnectionAdapters::PostgreSQL::TableDefinition.prepend(PostgresSchemaCompat::TableDefinition)
  ActiveRecord::ConnectionAdapters::PostgreSQLAdapter.prepend(PostgresSchemaCompat::SchemaStatements)
end

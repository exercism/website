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
# 3. Case-insensitive matching. MySQL compares strings without regard to case
#    (utf8mb4_unicode_ci), and Postgres does not. The columns listed in
#    CASE_INSENSITIVE_COLUMNS become `citext`, so that lookups, LIKE searches
#    and unique indexes on them keep ignoring case.
# 4. String length. MySQL's `t.string` is varchar(255) and rejects longer
#    values. Postgres has no limit by default, so each string column gets 255.
# 5. Datetime precision and defaults. `precision: nil` becomes timestamp(0), as
#    in MySQL, and CURRENT_TIMESTAMP defaults become statement_timestamp().
#
# `charset:` and `collation:` on create_table are already ignored by the
# Postgres adapter.
module PostgresSchemaCompat
  MYSQL_JSON_LENGTH = /json_length\(`(\w+)`\)/

  # Columns where people type values, or where a URL can arrive in the wrong
  # case. Every other string column compares case-sensitively on Postgres.
  CASE_INSENSITIVE_COLUMNS = {
    "users" => %w[handle email unconfirmed_email],
    "user_data" => %w[github_username bootcamp_affiliate_coupon_code bootcamp_free_coupon_code],
    "github_organization_members" => %w[username],
    "github_issues" => %w[opened_by_username],
    "github_pull_requests" => %w[author_username merged_by_username],
    "github_pull_request_reviews" => %w[reviewer_username],
    "github_tasks" => %w[opened_by_username],
    "team_invitations" => %w[email],
    "user_block_domains" => %w[domain],
    "friendly_id_slugs" => %w[slug],
    "tracks" => %w[slug],
    "exercises" => %w[slug],
    "track_concepts" => %w[slug],
    "teams" => %w[slug],
    "blog_posts" => %w[slug],
    "partners" => %w[slug],
    "mailshots" => %w[slug],
    "generic_exercises" => %w[slug],
    "documents" => %w[slug],
    "exercise_approaches" => %w[slug],
    "exercise_articles" => %w[slug],
    "community_stories" => %w[slug],
    "bootcamp_projects" => %w[slug],
    "bootcamp_concepts" => %w[slug],
    "bootcamp_exercises" => %w[slug],
    "bootcamp_custom_functions" => %w[name],
    "badges" => %w[name],
    "github_team_members" => %w[team_name],
    "github_issue_labels" => %w[name],
    "exercise_tags" => %w[tag],
    "solution_tags" => %w[tag],
    "site_tags" => %w[tag],
    "track_tags" => %w[tag],
    "user_reputation_periods" => %w[user_handle],
    "course_enrollments" => %w[email access_code],
    "user_bootcamp_data" => %w[email access_code],
    "partner_perks" => %w[general_voucher_code insiders_voucher_code],
    "research_experiments" => %w[slug]
  }.freeze

  # `bin/rails postgres:load_tables` turns this on, so that the schema load
  # creates tables, columns and primary keys only. `postgres:finish_schema`
  # (lib/postgres_schema_finisher.rb) adds the rest after the data has been
  # copied in.
  class << self
    attr_writer :tables_only

    def tables_only? = @tables_only == true
  end

  module TableDefinition
    def index(...)
      super(...) unless PostgresSchemaCompat.tables_only?
    end

    # The generated `user_data.has_roles` column.
    def virtual(...)
      super(...) unless PostgresSchemaCompat.tables_only?
    end

    def new_column_definition(name, type, **options)
      options = options.except(:size)

      if type == :string && PostgresSchemaCompat::CASE_INSENSITIVE_COLUMNS.fetch(self.name.to_s, []).include?(name.to_s)
        type = :citext
        options = options.except(:limit)
      end

      # MySQL's `t.string` is varchar(255) and rejects longer values. Postgres
      # has no limit unless asked, so ask for the same one.
      options = { limit: 255, **options } if type == :string

      # `precision: nil` in a MySQL dump is a datetime without fractional
      # seconds. On Postgres it would be a timestamp with microseconds, and then
      # a value in memory (which Rails rounds to the column's precision) would
      # differ from the stored one.
      options = options.merge(precision: 0) if type == :datetime && options.key?(:precision) && options[:precision].nil?

      # MySQL's CURRENT_TIMESTAMP is the time of the statement, but Postgres's
      # is the time the transaction started, so rows inserted by one test or
      # one request would all get the same default.
      default = options[:default]
      if default.respond_to?(:call) && default.().to_s.match?(/\ACURRENT_TIMESTAMP(\(\d\))?\z/)
        options = options.merge(default: -> { "statement_timestamp()" })
      end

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
    def create_table(table_name, **options, &block)
      if PostgresSchemaCompat::CASE_INSENSITIVE_COLUMNS.key?(table_name.to_s) && !extension_enabled?("citext")
        enable_extension "citext"
      end

      super
    end

    def add_foreign_key(...)
      super(...) unless PostgresSchemaCompat.tables_only?
    end

    def add_index(...)
      super(...) unless PostgresSchemaCompat.tables_only?
    end

    def add_column(table_name, column_name, type, **options)
      super(table_name, column_name, type, **options.except(:size))
    end
  end
end

ActiveSupport.on_load(:active_record_postgresqladapter) do
  ActiveRecord::ConnectionAdapters::PostgreSQL::TableDefinition.prepend(PostgresSchemaCompat::TableDefinition)
  ActiveRecord::ConnectionAdapters::PostgreSQLAdapter.prepend(PostgresSchemaCompat::SchemaStatements)
end

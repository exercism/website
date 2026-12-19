# frozen_string_literal: true

class ApplicationRecord < ActiveRecord::Base
  self.abstract_class = true

  extend HasMarkdownField

  def just_created? = id_previously_changed?

  # Like with_lock, but other transactions can still insert and update rows that
  # reference this one. A foreign key check waits for with_lock's FOR UPDATE,
  # so two transactions that each lock a row and reference the other's deadlock.
  def with_no_key_lock(&) = with_lock("FOR NO KEY UPDATE", &)

  # The approximate number of rows, from Postgres's statistics. A table that
  # has never been analysed has no estimate (reltuples is -1), and the estimate
  # for a small table can be stale, so below this size we count the rows.
  SMALL_TABLE_ROWS = 10_000

  def self.estimated_count
    estimate = connection.select_value(
      "SELECT reltuples::bigint FROM pg_class WHERE oid = #{connection.quote(quoted_table_name)}::regclass"
    ).to_i
    return estimate if estimate >= SMALL_TABLE_ROWS

    count
  end

  # Finds rows whose column starts with the term, ignoring case.
  # The column needs a matching index, which lets Postgres turn the prefix LIKE
  # into an index range whatever the database collation is:
  #
  #   CREATE INDEX ... ON <table> (lower(<column>::text) text_pattern_ops)
  #
  # A plain index on the column cannot be used for this, and neither can ILIKE
  # on a citext column. The query must use exactly the expression in the index.
  # A blank term matches nothing.
  def self.where_starts_with(column, term)
    return none if term.blank?

    quoted_column = "#{quoted_table_name}.#{connection.quote_column_name(column)}"
    where("lower(#{quoted_column}::text) LIKE ?", "#{sanitize_sql_like(term.to_s.downcase)}%")
  end
end

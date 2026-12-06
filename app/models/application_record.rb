# frozen_string_literal: true

class ApplicationRecord < ActiveRecord::Base
  self.abstract_class = true

  extend HasMarkdownField

  def just_created? = id_previously_changed?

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

  # Finds rows whose column starts with the term, ignoring case. Suits citext
  # or other case-insensitive columns that have a btree index.
  # The range lets Postgres use the index. The ILIKE keeps the result exact,
  # because the database collation can order characters such as "-" and "_"
  # differently from their codepoints, which lets a few wrong rows into the
  # range. ILIKE alone would scan the whole table.
  # A blank term matches nothing.
  def self.where_starts_with(column, term)
    term = term.to_s.downcase
    return none if term.empty?

    quoted_column = "#{quoted_table_name}.#{connection.quote_column_name(column)}"
    where(column => term...prefix_upper_bound(term)).
      where("#{quoted_column} ILIKE ?", "#{sanitize_sql_like(term)}%")
  end

  # The smallest string that sorts after every string starting with the term.
  # We add one to the last character's codepoint. Ruby's String#succ would
  # carry over instead ("ihz".succ is "iia"), which lets other strings in.
  def self.prefix_upper_bound(term)
    term[0...-1] + (term[-1].ord + 1).chr(Encoding::UTF_8)
  end
end

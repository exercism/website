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
end

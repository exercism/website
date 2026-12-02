# The website runs on MySQL until the production database moves to Postgres.
# This module holds the few places where the two databases need different SQL,
# so that callers don't each check the adapter themselves.
module DatabaseAdapter
  module_function

  def postgres? = ActiveRecord::Base.connection.adapter_name.match?(/postg/i)

  # A random ordering. Pass it to `order`.
  def random = Arel.sql(postgres? ? "RANDOM()" : "RAND()")

  # Case-insensitive LIKE. MySQL's LIKE already ignores case (with our
  # collation), but Postgres's doesn't.
  def like = postgres? ? "ILIKE" : "LIKE"

  # A condition for a JSON array column holding a value. The condition has one
  # `?` placeholder, which takes the value as JSON (for example `'"admin"'`).
  def json_contains(column)
    postgres? ? "#{column}::jsonb @> ?::jsonb" : "JSON_CONTAINS(#{column}, ?, '$')"
  end

  # The number of elements in a JSON array column.
  def json_length(column)
    postgres? ? "json_array_length(#{column})" : "JSON_LENGTH(#{column})"
  end

  # The whole number of seconds from one datetime column to another.
  def seconds_between(from, to)
    postgres? ? "TRUNC(EXTRACT(EPOCH FROM (#{to} - #{from})))::bigint" : "TIMESTAMPDIFF(SECOND, #{from}, #{to})"
  end

  # A datetime column as "YYYY-MM-DD".
  def date_string(column)
    postgres? ? "TO_CHAR(#{column}, 'YYYY-MM-DD')" : "DATE_FORMAT(#{column}, '%Y-%m-%d')"
  end

  # A new random UUID, as SQL.
  def uuid = postgres? ? "gen_random_uuid()" : "UUID()"

  # The day of the year (1 to 366) of a datetime column.
  def day_of_year(column)
    postgres? ? "EXTRACT(DOY FROM #{column})::int" : "DAYOFYEAR(#{column})"
  end

  # The week of the year of a datetime column, as MySQL's WEEK() counts it:
  # weeks start on Sunday, and days before the year's first Sunday are week 0.
  def week_of_year(column)
    if postgres?
      "FLOOR((EXTRACT(DOY FROM #{column}) + 6 - EXTRACT(DOW FROM #{column})) / 7)::int"
    else
      "WEEK(#{column})"
    end
  end

  # An ordering that follows the given list of values, like MySQL's FIND_IN_SET.
  # Values missing from the list sort first.
  def order_by_list(column, values)
    whens = values.each_with_index.map do |value, idx|
      "WHEN #{ActiveRecord::Base.connection.quote(value)} THEN #{idx + 1}"
    end
    Arel.sql("CASE #{column} #{whens.join(' ')} ELSE 0 END")
  end
end

# Reads the date in a search's `after` or `before`, written YYYY-MM-DD.
# It returns nil for a blank or invalid date.
class Forum::Thread::ParseSearchDate
  include Mandate

  initialize_with :string

  def call
    return nil unless string.to_s.strip.match?(/\A\d{4}-\d{2}-\d{2}\z/)

    Date.iso8601(string.to_s.strip)
  rescue Date::Error
    nil
  end
end

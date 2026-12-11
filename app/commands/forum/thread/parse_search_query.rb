# Reads the text of a forum search into the words to look for and the filters
# typed among them (see "Searching" in docs/context/forum.md for the syntax).
# A filter it doesn't recognise, or that has a value it can't read, stays in
# the words, like "status:later". The short forms are words too unless they
# name something, so "#include" and "@Override" can be searched for: "@alice"
# is a filter only if alice is a user, and "#ruby" only if ruby is a category.
# The long forms (user:alice, category:ruby) are always filters, and Search
# finds nothing for a name that doesn't exist.
#
# `after` and `before` are dates from elsewhere, such as the API's own
# parameters, and narrow the dates typed in the text. `after` is included and
# `before` is not: the search runs from the start of the `after` day up to the
# start of the `before` day.
class Forum::Thread::ParseSearchQuery
  include Mandate

  initialize_with :text, after: nil, before: nil

  MAX_LENGTH = 300

  STATUSES = %w[open locked resolved unresolved noreplies].freeze
  SCOPES = { "title" => :title, "first" => :first, "replies" => :replies }.freeze
  PERSONAL = %w[likes posted started watching unseen].freeze
  ORDERS = %w[latest oldest likes views relevance].freeze
  COUNTS = { "min_posts" => :min_posts, "max_posts" => :max_posts, "min_views" => :min_views, "max_views" => :max_views }.freeze

  # A word, or a quoted phrase, or a filter with a quoted value, such as user:"alice".
  TOKEN = /[^\s"]*"[^"]*(?:"|\z)|\S+/
  HANDLE = /\A[\w.-]+\z/
  PATH = %r{\A[a-z0-9-]+(?:[/:][a-z0-9-]+)?\z}i
  SLUG = /\A[a-z0-9_+#.-]+\z/i

  def call
    words = []
    text.to_s.squish.first(MAX_LENGTH).scan(TOKEN).each { |token| words << token unless consume(token) }
    query.terms = words.join(" ")
    query.after = [query.after, after].compact.max
    query.before = [query.before, before].compact.min
    query
  end

  private
  memoize
  def query = Forum::SearchQuery.new

  def consume(token)
    case token
    when /\A@([\w.-]+)\z/ then user?(::Regexp.last_match(1)) && add(query.users, ::Regexp.last_match(1))
    when /\A#(.+)\z/ then categories?(::Regexp.last_match(1)) && add_categories(::Regexp.last_match(1))
    when /\A([a-z_]+):(.+)\z/i then filter(::Regexp.last_match(1).downcase,
      ::Regexp.last_match(2).delete_prefix('"').delete_suffix('"').strip)
    else false
    end
  end

  def filter(key, value)
    return false if value.blank?

    case key
    when "user", "users" then add_list(query.users, value) { |v| HANDLE.match?(v.delete_prefix("@")) ? v.delete_prefix("@") : nil }
    when "started", "created" then add_list(query.started_by, value) do |v|
      HANDLE.match?(v.delete_prefix("@")) ? v.delete_prefix("@") : nil
    end
    when "category", "categories" then add_categories(value)
    when "track", "tracks" then add_list(query.tracks, value) { |v| SLUG.match?(v) ? v.downcase : nil }
    when "exercise", "exercises" then add_list(query.exercises, value) { |v| SLUG.match?(v) ? v.downcase : nil }
    when "locale", "locales" then add_list(query.locales, value) { |v| thread_locale(v) }
    when "status" then one_of(query.statuses, Forum::Thread::Filter::STATUS_ALIASES.fetch(value.downcase, value), STATUSES)
    when "in" then in_filter(value.downcase)
    when "with" then value.casecmp?("images") && (query.images = true)
    when "order" then ORDERS.include?(value.downcase) && (query.order = value.downcase.to_sym)
    when "after" then (date = read_date(value)) && (query.after = [query.after, date].compact.max)
    when "before" then (date = read_date(value)) && (query.before = [query.before, date].compact.min)
    when *COUNTS.keys then value.match?(/\A\d{1,9}\z/) && query.public_send("#{COUNTS[key]}=", value.to_i)
    else false
    end
  end

  def in_filter(value)
    if SCOPES.key?(value)
      add(query.scopes, SCOPES[value])
    elsif PERSONAL.include?(value)
      add(query.personal, value.to_sym)
    elsif value == "pinned"
      query.pinned = true
    else
      false
    end
  end

  def add(list, value)
    list << value unless list.include?(value)
    true
  end

  # "a,b" stands for either. The filter is used only if every value is readable.
  def add_list(list, value, &block)
    values = value.split(",").map(&:strip).reject(&:blank?).map(&block)
    return false if values.empty? || values.any?(&:nil?)

    values.each { |v| add(list, v) }
    true
  end

  # "pt-br" finds pt-BR, so the case needn't be typed right.
  def thread_locale(value) = Forum::THREAD_LOCALES.find { |locale| locale.casecmp?(value) }

  def user?(handle) = handle.casecmp?("me") || User.exists?(handle:)

  def categories?(value)
    value.split(",").all? { |path| Forum::Category.from_path(path.strip.downcase.tr(":", "/")) }
  end

  # "#ruby", "#parent:sub" and "category:parent/sub" are category paths.
  def add_categories(value) = add_list(query.categories, value) { |v| PATH.match?(v) ? v.downcase.tr(":", "/") : nil }

  def one_of(list, value, allowed)
    return false unless allowed.include?(value.downcase)

    add(list, value.downcase.to_sym)
  end

  # The first day of a year, a month or a day, or the day a number of days ago.
  # Both `after` and `before` use the start of the period, as Discourse does:
  # `after:2026` includes all of 2026, and `before:2026` stops on 1 January 2026.
  def read_date(value)
    case value
    when /\A\d{4}\z/ then Date.new(value.to_i, 1, 1)
    when /\A(\d{4})-(\d{2})\z/ then Date.new(::Regexp.last_match(1).to_i, ::Regexp.last_match(2).to_i, 1)
    when /\A\d{4}-\d{2}-\d{2}\z/ then Date.iso8601(value)
    when /\A\d{1,3}\z/ then Date.current - value.to_i
    end
  rescue Date::Error
    nil
  end
end

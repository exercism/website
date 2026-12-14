# The SQL condition that finds the word someone is still typing: a row of
# `table` (forum_threads or forum_posts) has every other word of the search,
# and a word that starts with the last one. "recursive functio" finds
# "recursive functions". Callers combine it with the search for the words as
# typed, which also finds other forms of the last word.
#
# Returns nil if the last word only counts as typed: it has fewer than three
# letters in a row, it is in quotes, or it is left out (-word). Nothing matches
# if the last word is one that Postgres treats as filler, such as "the".
class Forum::Thread::BuildPartialWordCondition
  include Mandate

  initialize_with :terms, :table

  # Each expression has its own GIN index, and Postgres uses the index only if
  # the expression here is the same.
  VECTORS = {
    "forum_threads" => "to_tsvector('#{Forum::SEARCH_PARTIAL_CONFIG}', forum_threads.title)",
    "forum_posts" => "to_tsvector('#{Forum::SEARCH_PARTIAL_CONFIG}', forum_posts.content_markdown)"
  }.freeze

  # Letters and digits, joined by single characters as in "Enum.map", "don't"
  # and "two-fer".
  LAST_WORD = /(?:\A|\s)([[:alnum:]]+(?:[^\s"[:alnum:]][[:alnum:]]+)*)[^\s"[:alnum:]]*\z/
  MIN_LETTERS = /[[:alnum:]]{3}/

  def call
    return nil unless last_word&.match?(MIN_LETTERS)
    return nil if quoted? || left_out?

    conditions = ["numnode(#{Forum.search_query_sql(last_word)}) > 0", "#{VECTORS.fetch(table)} @@ #{prefix_query}"]
    conditions << other_words_condition unless either_word?
    "(#{conditions.join(' AND ')})"
  end

  private
  # Filler words on their own make an empty query, which matches nothing.
  def other_words_condition
    query = Forum.search_query_sql(other_words)
    "(numnode(#{query}) = 0 OR #{table}.search_vector @@ #{query})"
  end

  # The word goes inside quotes in the query, where only ' and \ are special.
  def prefix_query
    escaped = last_word.gsub(/['\\]/) { |char| char * 2 }
    ApplicationRecord.sanitize_sql_array(["to_tsquery('#{Forum::SEARCH_PARTIAL_CONFIG}', ?)", "'#{escaped}':*"])
  end

  def quoted? = other_words.count('"').odd?

  # Postgres also reads "- word", with a space, as leaving the word out.
  def left_out? = other_words.match?(/-[^[:alnum:]]*\z/)

  # In "loop or functio", a row needs only one of the two.
  def either_word? = other_words.match?(/(?:\A|\s)or\z/i)

  memoize
  def text = Forum.search_text(terms)

  memoize
  def last_word = text[LAST_WORD, 1]

  memoize
  def other_words = text.sub(LAST_WORD, "")
end

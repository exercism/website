class Forum::Thread::BuildPartialWordCondition
  include Mandate

  initialize_with :terms, :table

  # Keep these expressions the same as the GIN indexes, because Postgres uses an index only when they match exactly.
  VECTORS = {
    "forum_threads" => "to_tsvector('#{Forum::SEARCH_PARTIAL_CONFIG}', forum_threads.title)",
    "forum_posts" => "to_tsvector('#{Forum::SEARCH_PARTIAL_CONFIG}', forum_posts.content_markdown)"
  }.freeze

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
  # Match every row when the other words are all filler words, because their query is empty and matches nothing.
  def other_words_condition
    query = Forum.search_query_sql(other_words)
    "(numnode(#{query}) = 0 OR #{table}.search_vector @@ #{query})"
  end

  # Double ' and \, because they are the only special characters inside quotes in a tsquery.
  def prefix_query
    escaped = last_word.gsub(/['\\]/) { |char| char * 2 }
    ApplicationRecord.sanitize_sql_array(["to_tsquery('#{Forum::SEARCH_PARTIAL_CONFIG}', ?)", "'#{escaped}':*"])
  end

  def quoted? = other_words.count('"').odd?

  # Match "- word" with a space too, because Postgres also reads it as leaving the word out.
  def left_out? = other_words.match?(/-[^[:alnum:]]*\z/)

  # Spot a trailing "or", as in "loop or functio", where a row needs only one of the two words.
  def either_word? = other_words.match?(/(?:\A|\s)or\z/i)

  memoize
  def text = Forum.search_text(terms)

  memoize
  def last_word = text[LAST_WORD, 1]

  memoize
  def other_words = text.sub(LAST_WORD, "")
end

class Forum::Thread::BuildPartialWordCondition
  include Mandate

  initialize_with :terms, :table

  # Postgres uses each GIN index only if the expression here matches it exactly.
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
  # Filler words on their own make an empty query, which matches nothing.
  def other_words_condition
    query = Forum.search_query_sql(other_words)
    "(numnode(#{query}) = 0 OR #{table}.search_vector @@ #{query})"
  end

  # Inside quotes in a tsquery, only ' and \ are special.
  def prefix_query
    escaped = last_word.gsub(/['\\]/) { |char| char * 2 }
    ApplicationRecord.sanitize_sql_array(["to_tsquery('#{Forum::SEARCH_PARTIAL_CONFIG}', ?)", "'#{escaped}':*"])
  end

  def quoted? = other_words.count('"').odd?

  # Postgres also reads "- word", with a space, as leaving the word out.
  def left_out? = other_words.match?(/-[^[:alnum:]]*\z/)

  # In "loop or functio", a row needs only one of the two words.
  def either_word? = other_words.match?(/(?:\A|\s)or\z/i)

  memoize
  def text = Forum.search_text(terms)

  memoize
  def last_word = text[LAST_WORD, 1]

  memoize
  def other_words = text.sub(LAST_WORD, "")
end

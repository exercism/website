# Searches threads with Postgres full-text search, on the search_vector
# columns of forum_threads and forum_posts (see Forum::SEARCH_CONFIG), and with
# the filters typed in the search box (see Forum::Thread::ParseSearchQuery).
# A thread matches if its title or any of its posts matches. Title matches
# count double. A search with filters and no words lists the threads that meet
# the filters. A deleted opening post is never searched, for anyone. Only
# the threads in the user's lists are searched (Forum::Thread.listed_for), and
# only the posts they can read (Forum::Post.readable_by_sql).
# Restricted categories are searched only when `user` can see them (a
# moderator, or a member of the category's audience), so the result depends on
# who is searching.
#
# The words are read the way web search boxes read them: every word has to be
# there, "a phrase in quotes" has to appear as written, `or` allows either
# word, and `-word` leaves out threads that have it. Words that Postgres
# treats as filler, such as "how" and "to", are ignored, so a query made only
# of those finds nothing.
#
# The last word may still be being typed, so it also matches the words that
# start with it: "fun" finds "function" (see
# Forum::Thread::BuildPartialWordCondition). In relevance order, threads that
# have the whole word come before threads that only have a longer one.
#
# A filter about posts (a person, replies only, images, and the personal ones
# "in:likes" and "in:posted") means the search looks at posts and not titles.
# The thread must have a post that meets all of them, and the words must be in
# that same post. A filter about threads (category, track, status and so on)
# applies to the thread.
#
# `after` and `before` are dates. The search starts at the beginning of the
# `after` day and stops at the beginning of the `before` day. They limit the
# match to the posts written in that period, and to titles of threads started
# in it. A thread whose opening post is outside the period still matches on a
# later post inside it. `category` and `track` filter the same way as typing
# them in the search box.
#
# To rank by relevance, Postgres scores each match with ts_rank, which reads
# the match's whole search_vector. A common word such as "test" matches
# thousands of posts, so relevance scores only the newest matches: the
# MAX_SCORED_MATCHES newest posts and the MAX_SCORED_MATCHES newest titles that
# match and meet the filters. "Newest" goes by id, so Postgres can read back
# through the primary key and stop once it has enough. The newest
# MAX_SCORED_MATCHES posts and titles that match the last word as the start of
# a word are added to these, without a ts_rank score. The results, and their
# count, are the threads those matches belong to. The other orders don't use
# the score, so they list every thread that matches.
class Forum::Thread::Search
  include Mandate

  initialize_with :query, category: nil, track: nil, locale: nil, user: nil, after: nil, before: nil, page: 1, per: Forum::Thread::PER_PAGE

  ORDERS = {
    latest: "forum_threads.last_posted_at DESC, forum_threads.id DESC",
    oldest: "forum_threads.created_at ASC, forum_threads.id ASC",
    likes: "forum_threads.likes_count DESC, forum_threads.last_posted_at DESC",
    views: "forum_threads.views_count DESC, forum_threads.last_posted_at DESC",
    relevance: "search_score DESC NULLS LAST, forum_search_hits.partial_score DESC NULLS LAST, forum_threads.last_posted_at DESC"
  }.freeze

  # Scoring these takes a few milliseconds, even for a word in every post.
  MAX_SCORED_MATCHES = 100

  def call
    return empty if search.empty? || hits_sql.nil? || (search.personal.any? && user.nil?)

    filtered_threads.
      joins(Arel.sql("INNER JOIN (#{hits_sql}) forum_search_hits ON forum_search_hits.thread_id = forum_threads.id")).
      select("forum_threads.*, forum_search_hits.score AS search_score").
      includes(:track, :exercise, :first_post_status, user: :profile, last_post_user: :profile).
      order(Arel.sql(ORDERS.fetch(order))).page(page).per(per)
  end

  private
  def empty = Forum::Thread.none.page(page).per(per)

  memoize
  def search = Forum::Thread::ParseSearchQuery.(query.to_s, after:, before:)

  def order = search.order || :relevance

  # The threads in the user's lists that meet the filters about threads.
  memoize
  def filtered_threads
    threads = Forum::Thread.listed_for(user)
    threads = filter_by_category(threads)
    threads = filter_by_track(threads)
    threads = filter_by_locale(threads)
    threads = filter_by_status(threads)
    threads = filter_by_people(threads)
    threads = filter_by_counts(threads)
    filter_by_personal_list(threads)
  end

  def filter_by_category(threads)
    if search.categories.any?
      threads = threads.where(category: search.categories.flat_map { |path| with_subcategories(Forum::Category.from_path(path)) })
    end
    threads = threads.where(category: with_subcategories(category)) if category
    threads
  end

  # A parent category's threads include its subcategories'. A category that
  # the person searching can't see has no threads for them.
  def with_subcategories(category)
    return [] unless category&.visible_to?(user)

    [category, *category.subcategories]
  end

  def filter_by_track(threads)
    threads = threads.where(track_id: track.id) if track
    if search.tracks.any?
      ids = Track.where(slug: search.tracks - [Forum::GENERAL_SLUG]).pluck(:id)
      ids << nil if search.tracks.include?(Forum::GENERAL_SLUG)
      threads = threads.where(track_id: ids)
    end
    threads = threads.where(exercise_id: Exercise.where(slug: search.exercises).select(:id)) if search.exercises.any?
    threads
  end

  def filter_by_locale(threads)
    threads = threads.where(locale:) if locale
    threads = threads.where(locale: search.locales) if search.locales.any?
    threads
  end

  def filter_by_status(threads)
    search.statuses.each do |status|
      threads = case status
                when :open then threads.where(locked_at: nil)
                when :locked then threads.where.not(locked_at: nil)
                when :resolved then threads.resolved
                when :unresolved then threads.unresolved
                when :noreplies then threads.where("forum_threads.posts_count <= 1")
                end
    end
    threads = threads.where.not(pinned_at: nil) if search.pinned
    threads
  end

  def filter_by_people(threads)
    return threads if search.started_by.empty?

    threads.where(user_id: Forum::Thread::ResolveSearchUsers.(search.started_by, user))
  end

  def filter_by_counts(threads)
    threads = threads.where("forum_threads.posts_count >= ?", search.min_posts) if search.min_posts
    threads = threads.where("forum_threads.posts_count <= ?", search.max_posts) if search.max_posts
    threads = threads.where("forum_threads.views_count >= ?", search.min_views) if search.min_views
    threads = threads.where("forum_threads.views_count <= ?", search.max_views) if search.max_views
    threads
  end

  # The filters that depend on who is searching. "in:likes" and "in:posted"
  # are about posts, so they are in the post conditions.
  def filter_by_personal_list(threads)
    personal = search.personal
    threads = threads.where(user_id: user.id) if personal.include?(:started)
    threads = threads.where(id: Forum::ThreadWatch.watching.where(user_id: user.id).select(:thread_id)) if personal.include?(:watching)
    if personal.include?(:unseen)
      threads = threads.where(id: Forum::Thread::Filter.(user:, filter: "unread").select("forum_threads.id"))
    end
    threads
  end

  # The threads that match, and how well. Nil if nothing can match, as for
  # "in:title" together with "@alice".
  memoize
  def hits_sql
    parts = [*title_hits_sqls, *post_hits_sqls]
    return nil if parts.empty?

    "SELECT thread_id, SUM(score) AS score, SUM(partial_score) AS partial_score " \
      "FROM (#{parts.join(' UNION ALL ')}) forum_search_scores GROUP BY thread_id"
  end

  # A title counts unless the search is about who wrote posts or what they have.
  # It counts double.
  def title_hits_sqls
    return [] if search.about_posts?

    conditions = date_conditions("forum_threads.created_at")
    hits_sqls("forum_threads", "forum_threads.id", conditions, weight: 2)
  end

  def post_hits_sqls
    return [] if search.scopes.include?(:title)
    return [] unless search.terms.present? || search.post_filters?

    conditions = Forum::Thread::BuildSearchPostConditions.(search, user:)
    hits_sqls("forum_posts", "forum_posts.thread_id", conditions, weight: 1)
  end

  # The rows of `table` that match, each as a thread_id, a score and a
  # partial_score: those that have the words as typed, then those that have a
  # word starting with the last one. Without words, every row that meets the
  # conditions matches.
  def hits_sqls(table, thread_id, conditions, weight:)
    return [unscored_sql(table, thread_id, conditions)] if search.terms.blank?

    whole = conditions + ["#{table}.search_vector @@ #{tsquery}"]
    partial = partial_matches_sql(table)
    if order == :relevance
      hits = [whole_scores_sql(table, thread_id, whole, weight)]
      hits << partial_scores_sql(partial, thread_id, conditions, weight) if partial
    else
      hits = [unscored_sql(table, thread_id, whole)]
      hits << unscored_sql(partial, thread_id, conditions) if partial
    end
    hits
  end

  # Stands in for `table`, with only the rows that have a word starting with
  # the last one. OFFSET 0 makes Postgres find these first, with the GIN index.
  # Without it, Postgres often reads the rows another way and parses the text
  # of each one to check it, which is slow.
  def partial_matches_sql(table)
    partial_word = Forum::Thread::BuildPartialWordCondition.(search.terms, table)
    "(SELECT * FROM #{table} WHERE #{partial_word} OFFSET 0) #{table}" if partial_word
  end

  def unscored_sql(from, thread_id, conditions)
    "SELECT #{thread_id} AS thread_id, 0::real AS score, 0 AS partial_score FROM #{from} WHERE #{conditions.join(' AND ')}"
  end

  def whole_scores_sql(table, thread_id, conditions, weight)
    newest = newest_sql("#{thread_id} AS thread_id, #{table}.search_vector", table, thread_id, conditions)
    "SELECT thread_id, ts_rank(search_vector, #{tsquery}) * #{weight} AS score, NULL::integer AS partial_score " \
      "FROM (#{newest}) forum_search_newest"
  end

  def partial_scores_sql(from, thread_id, conditions, weight)
    newest = newest_sql("#{thread_id} AS thread_id", from, thread_id, conditions)
    "SELECT thread_id, NULL::real AS score, #{weight} AS partial_score FROM (#{newest}) forum_search_newest_partial"
  end

  # The newest MAX_SCORED_MATCHES matching rows in the filtered threads.
  def newest_sql(columns, from, thread_id, conditions)
    conditions += ["#{thread_id} IN (#{filtered_threads.select(:id).to_sql})"]
    "SELECT #{columns} FROM #{from} WHERE #{conditions.join(' AND ')} ORDER BY id DESC LIMIT #{MAX_SCORED_MATCHES}"
  end

  def tsquery = Forum.search_query_sql(search.terms)

  def date_conditions(column)
    conditions = ["TRUE"]
    conditions << ApplicationRecord.sanitize_sql_array(["#{column} >= ?", search.after.beginning_of_day]) if search.after
    conditions << ApplicationRecord.sanitize_sql_array(["#{column} < ?", search.before.beginning_of_day]) if search.before
    conditions
  end
end

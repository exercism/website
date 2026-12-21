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

  # ts_rank reads each match's whole search_vector, so relevance scores only this many newest matches.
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

  # "in:likes" and "in:posted" are about posts, so they are in the post conditions.
  def filter_by_personal_list(threads)
    personal = search.personal
    threads = threads.where(user_id: user.id) if personal.include?(:started)
    threads = threads.where(id: Forum::ThreadWatch.watching.where(user_id: user.id).select(:thread_id)) if personal.include?(:watching)
    if personal.include?(:unseen)
      threads = threads.where(id: Forum::Thread::Filter.(user:, filter: "unread").select("forum_threads.id"))
    end
    threads
  end

  memoize
  def hits_sql
    parts = [*title_hits_sqls, *post_hits_sqls]
    return nil if parts.empty?

    "SELECT thread_id, SUM(score) AS score, SUM(partial_score) AS partial_score " \
      "FROM (#{parts.join(' UNION ALL ')}) forum_search_scores GROUP BY thread_id"
  end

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

  # OFFSET 0 makes Postgres use the GIN index first. Without it, Postgres often
  # parses the text of every row, which is slow.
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

  # Going by id lets Postgres read back through the primary key and stop early.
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

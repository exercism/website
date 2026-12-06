# Searches thread titles and post content with Postgres full-text search, on
# the search_vector columns of forum_threads and forum_posts (see
# Forum::SEARCH_CONFIG). A thread matches if its title or any of its posts
# matches. Title matches count double. Deleted threads and posts are never
# searched, for anyone. Staff-only categories are searched only when `user` is
# a moderator, so the result depends on who is searching.
#
# The query is read the way web search boxes read it: every word has to be
# there, "a phrase in quotes" has to appear as written, `or` allows either
# word, and `-word` leaves out threads that have it. Words that Postgres
# treats as filler, such as "how" and "to", are ignored, so a query made only
# of those finds nothing.
#
# `after` and `before` are dates, and both days are included. They limit the
# match to the posts written in that period, and to titles of threads started
# in it. A thread whose opening post is outside the period still matches on a
# later post inside it.
class Forum::Thread::Search
  include Mandate

  initialize_with :query, category: nil, track: nil, resolved: nil, user: nil, after: nil, before: nil, page: 1, per: Forum::Thread::PER_PAGE

  def call
    return Forum::Thread.none.page(page).per(per) if terms.blank?

    threads = Forum::Thread.visible_to(user).not_deleted.
      joins(Arel.sql("INNER JOIN (#{hits_sql}) forum_search_hits ON forum_search_hits.thread_id = forum_threads.id")).
      select("forum_threads.*, forum_search_hits.score AS search_score").
      includes({ category: :parent }, :track, :exercise, user: :profile, last_post_user: :profile)
    threads = threads.where(category_id: [category.id, *category.subcategories.pluck(:id)]) if category
    threads = threads.where(track_id: track.id) if track
    threads = threads.resolved if resolved == true
    threads = threads.unresolved if resolved == false
    threads.order("search_score DESC, forum_threads.last_posted_at DESC").page(page).per(per)
  end

  private
  def hits_sql
    <<~SQL.squish
      SELECT thread_id, SUM(score) AS score FROM (
        SELECT id AS thread_id, ts_rank(search_vector, #{tsquery}) * 2 AS score
          FROM forum_threads WHERE search_vector @@ #{tsquery}#{dates_sql('created_at')}
        UNION ALL
        SELECT thread_id, ts_rank(search_vector, #{tsquery}) AS score
          FROM forum_posts WHERE deleted_at IS NULL AND search_vector @@ #{tsquery}#{dates_sql('created_at')}
      ) forum_search_scores GROUP BY thread_id
    SQL
  end

  memoize
  def tsquery = Forum.search_query_sql(query)

  def dates_sql(column)
    sql = +""
    sql << ApplicationRecord.sanitize_sql([" AND #{column} >= ?", after.beginning_of_day]) if after
    sql << ApplicationRecord.sanitize_sql([" AND #{column} < ?", (before + 1.day).beginning_of_day]) if before
    sql
  end

  def terms = query.to_s.squish
end

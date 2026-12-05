# Searches thread titles and post content with MySQL FULLTEXT indexes.
# A thread matches if its title or any of its posts matches. Title matches
# count double. Deleted threads and posts are never searched, for anyone.
# Staff-only categories are searched only when `user` is a moderator, so the
# result depends on who is searching.
#
# `after` and `before` are dates, and both days are included. They limit the
# match to the posts written in that period, and to titles of threads started
# in it. A thread whose opening post is outside the period still matches on a
# later post inside it.
#
# MySQL ignores words shorter than innodb_ft_min_token_size (3 by default)
# and the words in its stopword list, so a query made only of those finds
# nothing.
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
    match_title = ApplicationRecord.sanitize_sql_array(["MATCH(title) AGAINST(? IN NATURAL LANGUAGE MODE)", terms])
    match_post = ApplicationRecord.sanitize_sql_array(["MATCH(content_markdown) AGAINST(? IN NATURAL LANGUAGE MODE)", terms])

    <<~SQL.squish
      SELECT thread_id, SUM(score) AS score FROM (
        SELECT id AS thread_id, #{match_title} * 2 AS score FROM forum_threads WHERE #{match_title}#{dates_sql('created_at')}
        UNION ALL
        SELECT thread_id, #{match_post} AS score FROM forum_posts WHERE deleted_at IS NULL AND #{match_post}#{dates_sql('created_at')}
      ) forum_search_scores GROUP BY thread_id
    SQL
  end

  def dates_sql(column)
    sql = +""
    sql << ApplicationRecord.sanitize_sql([" AND #{column} >= ?", after.beginning_of_day]) if after
    sql << ApplicationRecord.sanitize_sql([" AND #{column} < ?", (before + 1.day).beginning_of_day]) if before
    sql
  end

  memoize
  def terms = query.to_s.squish.first(200)
end

# For each search result, finds the post that best matches the query, and
# returns { thread_id => post }. A thread that matched only on its title gets
# its opening post. With `after` or `before`, only posts in that period count.
class Forum::Thread::RetrieveSearchMatches
  include Mandate

  initialize_with :thread_ids, :query, after: nil, before: nil

  def call
    best = Forum::Post.where(id: best_post_ids).index_by(&:thread_id)
    missing = thread_ids - best.keys
    Forum::Post.where(thread_id: missing, number: 1).find_each { |post| best[post.thread_id] = post } if missing.any?
    best
  end

  private
  # The ids come back with their scores, so the posts themselves load only
  # for the best match in each thread.
  def best_post_ids
    scored_posts.group_by(&:first).values.map { |rows| rows.max_by(&:last).second }
  end

  # [[thread_id, post_id, score], ...]
  def scored_posts
    tsquery = Forum.search_query_sql(query)
    posts = Forum::Post.not_deleted.where(thread_id: thread_ids).where("forum_posts.search_vector @@ #{tsquery}")
    posts = posts.where("forum_posts.created_at >= ?", after.beginning_of_day) if after
    posts = posts.where("forum_posts.created_at < ?", (before + 1.day).beginning_of_day) if before
    posts.pluck(:thread_id, :id, Arel.sql("ts_rank(forum_posts.search_vector, #{tsquery})"))
  end
end

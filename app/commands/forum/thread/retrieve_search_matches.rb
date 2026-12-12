# For each search result, finds the post that best matches the search, and
# returns { thread_id => post }. The best post is the one with the highest
# rank for the words, or the latest one when there are no words. If no post in
# the thread has the last word whole, it is the latest post that has a word
# starting with it (see Forum::Thread::BuildPartialWordCondition). A thread that
# matched only on its title gets its opening post. With `after` or `before`,
# only posts in that period count. The filters about posts, such as "@alice",
# apply too (see Forum::Thread::BuildSearchPostConditions).
class Forum::Thread::RetrieveSearchMatches
  include Mandate

  initialize_with :thread_ids, :query, after: nil, before: nil, user: nil

  def call
    best = Forum::Post.includes(:user).where(id: best_post_ids).index_by(&:thread_id)
    missing = thread_ids - best.keys
    Forum::Post.includes(:user).where(thread_id: missing, number: 1).find_each { |post| best[post.thread_id] = post } if missing.any?
    best
  end

  private
  memoize
  def search = Forum::Thread::ParseSearchQuery.(query.to_s, after:, before:)

  # The ids come back with their scores, so the posts themselves load only
  # for the best match in each thread.
  def best_post_ids
    scored_posts.group_by(&:first).values.map { |rows| rows.max_by { |_, id, whole, score| [whole, score, id] }.second }
  end

  # [[thread_id, post_id, 1 if it has the words as typed or 0, score], ...]
  def scored_posts
    return [] if search.scopes.include?(:title) || !(search.terms.present? || search.post_filters?)

    conditions = Forum::Thread::BuildSearchPostConditions.(search, user:)
    conditions << "(#{[whole, partial].compact.join(' OR ')})"
    Forum::Post.where(thread_id: thread_ids).where(conditions.join(" AND ")).
      pluck(:thread_id, :id, Arel.sql("(#{whole})::int"), Arel.sql(score))
  end

  def whole
    return "TRUE" if search.terms.blank?

    "forum_posts.search_vector @@ #{Forum.search_query_sql(search.terms)}"
  end

  def partial = Forum::Thread::BuildPartialWordCondition.(search.terms, "forum_posts")

  # The words' rank, or how recent the post is when there are none.
  def score
    return "extract(epoch from forum_posts.created_at)" if search.terms.blank?

    "ts_rank(forum_posts.search_vector, #{Forum.search_query_sql(search.terms)})"
  end
end

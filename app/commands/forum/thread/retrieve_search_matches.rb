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

  def best_post_ids
    scored_posts.group_by(&:first).values.map { |rows| rows.max_by { |_, id, whole, score| [whole, score, id] }.second }
  end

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

  def score
    return "extract(epoch from forum_posts.created_at)" if search.terms.blank?

    "ts_rank(forum_posts.search_vector, #{Forum.search_query_sql(search.terms)})"
  end
end

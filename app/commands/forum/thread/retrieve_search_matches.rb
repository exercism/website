# For each search result, finds the post that best matches the query, and
# returns { thread_id => post }. A thread that matched only on its title gets
# its opening post.
class Forum::Thread::RetrieveSearchMatches
  include Mandate

  initialize_with :thread_ids, :query

  def call
    best = matching_posts.group_by(&:thread_id).transform_values { |posts| posts.max_by(&:score) }
    missing = thread_ids - best.keys
    Forum::Post.where(thread_id: missing, number: 1).find_each { |post| best[post.thread_id] = post } if missing.any?
    best
  end

  private
  def matching_posts
    match = ApplicationRecord.sanitize_sql_array(["MATCH(content_markdown) AGAINST(? IN NATURAL LANGUAGE MODE)", query.to_s.squish])
    Forum::Post.not_deleted.where(thread_id: thread_ids).where(Arel.sql(match)).select("forum_posts.*, #{match} AS score").to_a
  end
end

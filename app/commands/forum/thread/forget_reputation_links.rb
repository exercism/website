class Forum::Thread::ForgetReputationLinks
  include Mandate

  queue_as :background

  initialize_with :thread_id

  def call
    user_ids.uniq.each { |user_id| Exercism.redis_cache_client.del(User::ReputationToken.cache_hash_for(user_id)) }
  end

  private
  # Find the earners by the tokens' uniqueness key, which still names people after their posts are gone.
  # Matching on the key scans the tokens table, so this command runs in a job.
  def user_ids
    sql = User::ReputationToken.sanitize_sql_array([<<~SQL.squish, User::ReputationTokens::ForumHelpToken.name, key_pattern])
      UPDATE user_reputation_tokens SET rendering_data_cache = '{}'
      WHERE type = ? AND uniqueness_key LIKE ?
      RETURNING user_id
    SQL
    User::ReputationToken.connection.select_values(sql)
  end

  def key_pattern = "%|forum_help|ForumThread##{thread_id}"
end

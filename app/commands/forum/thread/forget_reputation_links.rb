# Reputation earned in a thread stays when the thread is deleted, but the
# tokens' cached copies link to it, so they are built again without the link.
# Every token for the thread is found by its uniqueness key, whoever earned it,
# even someone whose posts went before the thread did. That scans the tokens,
# so this runs in a job, and makes one pass that also returns the earners.
class Forum::Thread::ForgetReputationLinks
  include Mandate

  queue_as :background

  initialize_with :thread_id

  def call
    user_ids.uniq.each { |user_id| Exercism.redis_cache_client.del(User::ReputationToken.cache_hash_for(user_id)) }
  end

  private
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

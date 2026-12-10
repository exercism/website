# Reputation earned in a thread stays when the thread is deleted, but the
# tokens' cached copies link to it, so they are built again without the link.
# Every token for the thread is found by its uniqueness key, whoever earned it,
# so this scans the tokens and runs in a job.
class Forum::Thread::ForgetReputationLinks
  include Mandate

  queue_as :background

  initialize_with :thread_id

  def call
    tokens = User::ReputationTokens::ForumHelpToken.where("uniqueness_key LIKE ?", "%|forum_help|ForumThread##{thread_id}")
    user_ids = tokens.distinct.pluck(:user_id)
    tokens.update_all("rendering_data_cache = '{}'")
    user_ids.each { |user_id| Exercism.redis_cache_client.del(User::ReputationToken.cache_hash_for(user_id)) }
  end
end

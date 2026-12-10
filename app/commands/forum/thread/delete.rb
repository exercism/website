# Deletes a thread with all its posts, and everything that depends on them, as
# Forum::Post::Delete does for one reply. Posts in other threads that replied
# to one of its posts stay, without their reply link. Review items about its
# posts keep what they said, as the moderators' record.
class Forum::Thread::Delete
  include Mandate

  initialize_with :thread, actor: nil

  def call
    ActiveRecord::Base.transaction do
      Moderation::CloseItemsAboutDeletedContent.(posts, actor:)
      thread.update_columns(resolution_post_id: nil, resolution_marked_by_id: nil)
      Forum::Post.where(reply_to_post_id: thread.posts.select(:id)).update_all(reply_to_post_id: nil)
      Forum::Draft.where(key: Forum::Draft.reply_key(thread)).destroy_all
      forget_reputation_links!
      posts.each(&:destroy!)
      thread.destroy!
    end
  end

  private
  # Reputation earned in the thread stays, but its cached copies link to the
  # thread, so they are built again without the link.
  def forget_reputation_links!
    user_ids = posts.map(&:user_id).uniq
    keys = user_ids.map { |user_id| "#{user_id}|forum_help|ForumThread##{thread.id}" }
    User::ReputationTokens::ForumHelpToken.where(uniqueness_key: keys).update_all("rendering_data_cache = '{}'")
    user_ids.each { |user_id| Exercism.redis_cache_client.del(User::ReputationToken.cache_hash_for(user_id)) }
  end

  memoize
  def posts = thread.posts.includes(:uploaded_image_references, :likes, :revisions, :notifications).to_a
end

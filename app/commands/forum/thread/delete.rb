# Deletes a thread with all its posts, and everything that depends on them, as
# Forum::Post::Delete does for one reply. Posts in other threads that replied
# to one of its posts stay, without their reply link. Review items about its
# posts keep what they said, as the moderators' record.
#
# A thread can have thousands of posts, so the rows go in a few statements,
# with no callbacks for each post.
class Forum::Thread::Delete
  include Mandate

  initialize_with :thread, actor: nil, check_deletable: false

  # The lock makes a reply or an answer that arrives meanwhile wait, and then
  # find the thread gone. With check_deletable, the actor's right to delete it
  # is checked under the lock, so a reply that arrived just before still counts.
  def call
    thread.with_lock do
      raise Forum::ThreadNotDeletableError if check_deletable && !thread.deletable_by?(actor)

      Moderation::CloseItemsAboutDeletedContent.([*posts, thread], actor:)
      thread.update_columns(resolution_post_id: nil, resolution_marked_by_id: nil)
      Forum::Post.where(reply_to_post_id: post_ids).update_all(reply_to_post_id: nil)
      Forum::Draft.where(key: Forum::Draft.reply_key(thread)).destroy_all
      delete_posts!
      thread.destroy!
    end
    Forum::Thread::ForgetReputationLinks.defer(thread.id)
    Forum::Thread::NotifyReaders.(thread)
  end

  private
  def delete_posts!
    Forum::PostRevision.where(post_id: post_ids).delete_all
    Forum::Like.where(post_id: post_ids).delete_all
    User::Notification.where(moderated_content_type: Forum::Post.polymorphic_name, moderated_content_id: post_ids).delete_all
    # Destroying a reference starts its image's day of grace.
    UploadedImage::Reference.where(referencer: posts).destroy_all
    Forum::Post.where(id: post_ids).delete_all
  end

  memoize
  def posts = thread.posts.select(:id).to_a

  def post_ids = posts.map(&:id)
end

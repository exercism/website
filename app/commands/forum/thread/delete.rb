class Forum::Thread::Delete
  include Mandate

  initialize_with :thread, actor: nil, check_deletable: false

  # Lock the thread, so a reply that arrives meanwhile waits and then finds it gone.
  # Check that it is deletable under the lock, so a reply that arrived just before still counts.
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
  # Delete the rows table by table, without each post's callbacks, because a thread can have thousands of posts.
  def delete_posts!
    Forum::PostRevision.where(post_id: post_ids).delete_all
    Forum::Like.where(post_id: post_ids).delete_all
    User::Notification.where(moderated_content_type: Forum::Post.polymorphic_name, moderated_content_id: post_ids).delete_all
    # Destroy the references, because destroying one starts its image's day of grace before the cleanup.
    UploadedImage::Reference.where(referencer: posts).destroy_all
    Forum::Post.where(id: post_ids).delete_all
  end

  memoize
  def posts = thread.posts.select(:id).to_a

  def post_ids = posts.map(&:id)
end

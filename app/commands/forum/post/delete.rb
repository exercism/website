class Forum::Post::Delete
  include Mandate

  initialize_with :post, actor: nil

  # Every check runs under the thread's lock, so a reply that arrives meanwhile never goes with the thread.
  def call
    thread.with_lock do
      post.reload
      next delete_thread! if deletes_thread?

      Moderation::CloseItemsAboutDeletedContent.([post], actor:)
      unmark_resolution!
      opening_post? ? clear_opening_post! : remove_reply!
      next delete_thread! if thread_left_without_others?

      update_visibility!
      Forum::Thread::UpdateCounts.(thread)
      opening_post? ? :opening_post_cleared : :reply_removed
    end
  end

  private
  def opening_post? = post.number == 1
  def deletes_thread? = post.deletes_thread?

  def delete_thread!
    Forum::Thread::Delete.(thread, actor:)
    :thread_deleted
  end

  def thread_left_without_others?
    !opening_post? && Forum::Post.where(thread_id: thread.id, number: 1).not_deleted.none? && !thread.replied_to_by_others?
  end

  # An opening post is only cleared when someone else has a reply everyone sees.
  def update_visibility!
    return Forum::Thread::UpdateVisibility.(thread, visibility: true) if opening_post?

    Forum::Thread::UpdateVisibility.(thread)
  end

  def unmark_resolution!
    thread.update_columns(resolution_post_id: nil, resolution_marked_by_id: nil) if thread.resolution_post_id == post.id
  end

  def remove_reply!
    Forum::Post.where(reply_to_post_id: post.id).update_all(reply_to_post_id: nil)
    post.destroy!
  end

  # Nothing is left to check, so a flagged post stops keeping the thread out of lists.
  def clear_opening_post!
    post.revisions.destroy_all
    post.likes.destroy_all
    post.notifications.destroy_all
    post.uploaded_image_references.destroy_all
    post.update_columns(
      content_markdown: "", content_html: "", deleted_at: Time.current,
      edited_at: nil, revisions_count: 0, likes_count: 0, moderation_status: :skipped
    )
  end

  # Kept from before post.reload, which would load the thread again.
  memoize
  def thread = post.thread
end

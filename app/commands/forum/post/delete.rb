# Deletes a post, with its edit history, likes and notifications. A deleted
# reply is removed. Posts that replied to it stay, without their reply link.
#
# Deleting the opening post deletes the whole thread, unless its author deletes
# it after someone else has replied. Then the thread stays, so the replies still
# make sense, and the post keeps its place with its content gone. When a
# moderator deletes someone else's opening post, or rejects it, the thread goes.
# So does a thread whose opening post was deleted, once the last reply from
# someone else goes.
#
# It returns what it did: :reply_removed, :opening_post_cleared or :thread_deleted.
class Forum::Post::Delete
  include Mandate

  initialize_with :post, actor: nil, rejected: false

  def call
    return delete_thread! if deletes_thread?

    # The lock keeps a new reply or answer from landing on the post meanwhile.
    thread.with_lock do
      Moderation::CloseItemsAboutDeletedContent.([post], actor:)
      unmark_resolution!
      opening_post? ? clear_opening_post! : remove_reply!
    end
    return delete_thread! if thread_left_without_others?

    Forum::Thread::UpdateCounts.(thread)
    opening_post? ? :opening_post_cleared : :reply_removed
  end

  private
  def opening_post? = post.number == 1
  def deletes_thread? = opening_post? && (rejected || post.deletes_thread_for?(actor))

  def delete_thread!
    Forum::Thread::Delete.(thread, actor:)
    :thread_deleted
  end

  def thread_left_without_others?
    !opening_post? && Forum::Post.where(thread_id: thread.id, number: 1).not_deleted.none? && !thread.replied_to_by_others?
  end

  def unmark_resolution!
    thread.update_columns(resolution_post_id: nil, resolution_marked_by_id: nil) if thread.resolution_post_id == post.id
  end

  def remove_reply!
    Forum::Post.where(reply_to_post_id: post.id).update_all(reply_to_post_id: nil)
    post.destroy!
  end

  # The search reads content_markdown, so the post drops out of it. Nothing is
  # left to check, so a flagged post stops keeping the thread out of lists.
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

  def thread = post.thread
end

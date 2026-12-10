# Deletes a thread with all its posts, and everything that depends on them, as
# Forum::Post::Delete does for one reply. Posts in other threads that replied
# to one of its posts stay, without their reply link. Review items about its
# posts keep what they said, as the moderators' record.
class Forum::Thread::Delete
  include Mandate

  initialize_with :thread, actor: nil

  # The lock makes a reply or an answer that arrives meanwhile wait, and then
  # find the thread gone.
  def call
    thread.with_lock do
      Moderation::CloseItemsAboutDeletedContent.(posts, actor:)
      thread.update_columns(resolution_post_id: nil, resolution_marked_by_id: nil)
      Forum::Post.where(reply_to_post_id: thread.posts.select(:id)).update_all(reply_to_post_id: nil)
      Forum::Draft.where(key: Forum::Draft.reply_key(thread)).destroy_all
      posts.each(&:destroy!)
      thread.destroy!
    end
    Forum::Thread::ForgetReputationLinks.defer(thread.id)
  end

  private
  memoize
  def posts = thread.posts.includes(:uploaded_image_references, :likes, :revisions, :notifications).to_a
end

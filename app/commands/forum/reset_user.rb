# Clears a user's forum data when their account is reset or deleted
# (User::ResetAccount). As with mentoring, their threads, posts and edits stay
# in the forum under the ghost user, so the conversations still make sense.
# Their likes, readings, watches and drafts are deleted. Their uploads that a
# post shows move to the ghost user, and the rest are deleted.
class Forum::ResetUser
  include Mandate

  initialize_with :user

  def call
    remove_likes!
    move_content_to_ghost!
    update_participants!
    delete_personal_records!
    handle_uploads!
  end

  private
  # A deleted post's likes are already off its thread's likes_count (see
  # Forum::Post::Delete), so only likes on posts that aren't deleted come off it.
  def remove_likes!
    ActiveRecord::Base.transaction do
      liked_posts = Forum::Post.where(id: likes.select(:post_id))
      liked_posts.where(deleted_at: nil).group(:thread_id).count.each do |thread_id, count|
        Forum::Thread.where(id: thread_id).update_all(["likes_count = GREATEST(likes_count - ?, 0)", count])
      end
      liked_posts.where("likes_count > 0").update_all("likes_count = likes_count - 1")
      likes.delete_all
    end
  end

  def move_content_to_ghost!
    Forum::Thread.where(user_id: user.id).update_all(user_id: User::GHOST_USER_ID)
    Forum::Thread.where(last_post_user_id: user.id).update_all(last_post_user_id: User::GHOST_USER_ID)
    Forum::Thread.where(resolution_marked_by_id: user.id).update_all(resolution_marked_by_id: User::GHOST_USER_ID)
    Forum::Post.where(user_id: user.id).update_all(user_id: User::GHOST_USER_ID)
    Forum::PostRevision.where(user_id: user.id).update_all(user_id: User::GHOST_USER_ID)
  end

  # Their posts are now the ghost user's, so the People columns change.
  def update_participants!
    Forum::Thread.where("? = ANY(participant_ids)", user.id).find_each { |thread| Forum::Thread::UpdatePosters.(thread) }
  end

  def delete_personal_records!
    Forum::ThreadReading.where(user_id: user.id).delete_all
    Forum::ThreadWatch.where(user_id: user.id).delete_all
    Forum::CategoryWatch.where(user_id: user.id).delete_all
    Forum::Draft.where(user_id: user.id).delete_all
  end

  # Images in a post keep loading, including in other posts that embed them.
  # Destroying an upload makes Active Storage purge its stored file in a job.
  # An upload that only a draft showed has lost its reference by now, so it is
  # destroyed with the rest.
  def handle_uploads!
    uploads = Forum::Upload.where(user_id: user.id)
    shown_by_a_post = Forum::UploadReference.where.not(post_id: nil).select(:upload_id)

    uploads.where(id: shown_by_a_post).update_all(user_id: User::GHOST_USER_ID)
    uploads.find_each(&:destroy!)
  end

  def likes = Forum::Like.where(user_id: user.id)
end

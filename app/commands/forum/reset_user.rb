# Clears a user's forum data when their account is reset or deleted
# (User::ResetAccount). As with mentoring, their threads, posts and edits stay
# in the forum under the ghost user, so the conversations still make sense.
# If the user is in purgatory or disabled, their posts are deleted instead.
# Their likes, readings, watches and drafts are deleted. UploadedImage::ResetUser
# deals with their uploaded images afterwards.
class Forum::ResetUser
  include Mandate

  initialize_with :user

  def call
    delete_held_posts!
    remove_likes!
    involved_threads = Forum::Thread.started_or_replied_to_by(user).ids
    move_content_to_ghost!
    update_visibility!(involved_threads)
    update_participants!
    delete_personal_records!
  end

  private
  # Others see an author in purgatory's posts as being checked, and a disabled
  # author's posts as deleted. The ghost user is neither, so its posts show to
  # everyone. No moderator cleared these posts, so they go. Replies go first,
  # and a post is looked up again each time, because deleting a post can take
  # its thread, and the user's other posts in it, with it.
  def delete_held_posts!
    return unless user.in_purgatory? || user.disabled?

    Forum::Post.where(user_id: user.id).order(number: :desc).pluck(:id).each do |id|
      post = Forum::Post.find_by(id:)
      Forum::Post::Delete.(post) if post && !post.deleted?
    end
  end

  def remove_likes!
    ActiveRecord::Base.transaction do
      liked_posts = Forum::Post.where(id: likes.select(:post_id))
      liked_posts.group(:thread_id).count.each do |thread_id, count|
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

  # A thread and a reply that are both the ghost user's now have the same
  # author, so the reply stops keeping the thread listed.
  def update_visibility!(thread_ids)
    Forum::Thread::UpdateVisibilities.(Forum::Thread.where(id: thread_ids))
  end

  # Their posts are now the ghost user's, so the People columns change.
  def update_participants!
    Forum::Thread.where("? = ANY(participant_ids)", user.id).find_each(&:update_posters_later)
  end

  def delete_personal_records!
    Forum::ThreadReading.where(user_id: user.id).delete_all
    watched_thread_ids = Forum::ThreadWatch.where(user_id: user.id).pluck(:thread_id)
    Forum::ThreadWatch.where(user_id: user.id).delete_all
    Forum::Thread::UpdateWatchersCount.(watched_thread_ids)
    Forum::CategoryWatch.where(user_id: user.id).delete_all
    # Destroying each draft destroys its references to uploaded images.
    Forum::Draft.where(user_id: user.id).destroy_all
  end

  def likes = Forum::Like.where(user_id: user.id)
end
